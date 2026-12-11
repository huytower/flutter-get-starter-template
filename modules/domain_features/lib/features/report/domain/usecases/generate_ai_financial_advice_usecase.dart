import 'dart:convert';

import 'package:catcher_2/catcher_2.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/ai/ai_fallback_preference_datasource.dart';
import '../../../../core/ai/ai_language.dart';
import '../../../../core/ai/ai_prompts.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../budget_limit/domain/entities/budget_anomaly_entity.dart';
import '../../../budget_limit/domain/entities/budget_insights_entity.dart';
import '../../../budget_limit/domain/usecases/get_budget_anomalies_usecase.dart';
import '../../../budget_limit/domain/usecases/get_budget_insights_usecase.dart';
import '../../../transaction/domain/entities/cash_flow_entity.dart';
import '../../../transaction/domain/usecases/get_monthly_cash_flow_usecase.dart';
import '../entities/ai_advice_entity.dart';
import '../entities/financial_runway_entity.dart';
import 'get_financial_runway_usecase.dart';

/// Generates the AI financial-advice narrative for the Report page.
///
/// Reads [GetMonthlyCashFlowUseCase] and [GetBudgetAnomaliesUseCase]
/// directly rather than only through [GetBudgetInsightsUseCase] — that
/// entity only exposes a deficit amount/anomaly count, but the prompt needs
/// real income/expense figures and per-category anomaly detail.
///
/// No consent/cap gating here — the caller (`ReportController`) already
/// did that, same assumption `ParseQuickEntryUseCase.parseWithCloud` makes.
@lazySingleton
class GenerateAiFinancialAdviceUseCase {
  GenerateAiFinancialAdviceUseCase(
    this._getInsights,
    this._getAnomalies,
    this._getRunway,
    this._getCashFlow,
    this._ai,
    this._aiPreferences,
  );

  final AiFallbackPreferenceDataSource _aiPreferences;

  final GetBudgetInsightsUseCase _getInsights;
  final GetBudgetAnomaliesUseCase _getAnomalies;
  final GetFinancialRunwayUseCase _getRunway;
  final GetMonthlyCashFlowUseCase _getCashFlow;
  final CcAiClient _ai;

  static const int _maxHighlightsPerSection = 3;

  /// The user turned AI features off ([CcValidationFailure.message]).
  static const String aiDisabledReason = 'ai_disabled';

  /// The device failed app attestation; same reason as the smart-entry flow.
  static const String deviceNotGenuineReason = 'device_not_genuine';

  /// The model returned nothing usable ([CcServerFailure.message]).
  static const String emptyResponseReason = 'empty_response';

  /// The model answered, but no valid advice section could be read.
  static const String invalidResponseReason = 'invalid_response';

  /// Never throws. Fails with a [CcValidationFailure] when AI is off
  /// ([aiDisabledReason]) or the device is not genuine
  /// ([deviceNotGenuineReason]), else a [CcServerFailure] for an empty or
  /// unreadable answer. A failed local data source degrades to null/empty for
  /// that one input rather than blocking advice generation entirely.
  Future<Result<AiAdviceEntity, CcFailure>> call({
    required String targetCurrency,
    required CurrencyConversionService conversionService,
    String? languageCode,
  }) async {
    if (!await _aiPreferences.hasGeminiEnabled()) {
      return const Error(CcValidationFailure(aiDisabledReason));
    }
    if (!await _aiPreferences.hasGenuineDevice()) {
      return const Error(CcValidationFailure(deviceNotGenuineReason));
    }
    final results = await Future.wait([
      _getInsights.call(),
      _getAnomalies.call(),
      _getRunway.call(),
      _getCashFlow.call(),
    ]);

    final insights = (results[0] as Result<BudgetInsightsEntity, dynamic>)
        .tryGetSuccess();
    final anomalies = (results[1] as Result<List<BudgetAnomalyEntity>, dynamic>)
        .tryGetSuccess();
    final runway = (results[2] as Result<FinancialRunwayEntity, dynamic>)
        .tryGetSuccess();
    final cashFlow = (results[3] as Result<CashFlowEntity, dynamic>)
        .tryGetSuccess();

    final convertedCashFlow = await _convertCashFlow(
      cashFlow,
      targetCurrency,
      conversionService,
    );
    final convertedAnomalies = await _convertAnomalies(
      anomalies ?? const [],
      targetCurrency,
      conversionService,
    );
    final convertedInsights = await _convertInsights(
      insights,
      targetCurrency,
      conversionService,
    );
    final convertedRunway = await _convertRunway(
      runway,
      targetCurrency,
      conversionService,
    );

    final language = AiLanguage.nameOf(languageCode);
    final prompt = AiPrompts.financialAdvice(
      cashFlow: convertedCashFlow,
      insights: convertedInsights,
      anomalies: convertedAnomalies,
      runway: convertedRunway,
      currencyCode: targetCurrency,
      language: language,
      formatMoney: (int vndAmount) {
        return MoneyFormatter.formatWithSymbol(
          vndAmount,
          currencyCode: targetCurrency,
        );
      },
    );

    try {
      final result = await _ai.generate(
        prompt: prompt,
        responseSchema: _buildResponseSchema(language),
      );
      final raw = result.text;
      if (raw == null || raw.trim().isEmpty) {
        final failure = result.failure;
        final errDetail = failure != null
            ? ' | Underlying Error: ${failure.cause}'
            : '';
        // Expected failures stay out of the crash webhook: a device that fails
        // App Check (emulator / not genuine) is already told so in the UI, and
        // once today's AI quota is used up, further failures are not actionable.
        if (await _shouldReportFailure(failure)) {
          Catcher2.reportCheckedError(
            Exception(
              'Gemini AI Financial Advice returned null or empty response$errDetail',
            ),
            StackTrace.current,
          );
        }
        if (failure?.kind == CcAiFailureKind.deviceAttestation) {
          _aiPreferences.markDeviceVerdict(isGenuine: false);
        }
        return Error(failureFor(failure));
      }

      final sections = _parseSections(raw);
      if (sections.isEmpty) {
        Catcher2.reportCheckedError(
          Exception(
            'Gemini AI Financial Advice parsing resulted in empty sections. Raw: $raw',
          ),
          StackTrace.current,
        );
        return const Error(CcServerFailure(invalidResponseReason));
      }

      return Success(
        AiAdviceEntity(sections: sections, generatedAt: DateTime.now()),
      );
    } catch (e, stack) {
      Catcher2.reportCheckedError(e, stack);
      return const Error(CcServerFailure(emptyResponseReason));
    }
  }

  /// The [CcFailure] for an AI call that produced no text.
  @visibleForTesting
  static CcFailure failureFor(CcAiFailure? failure) =>
      failure?.kind == CcAiFailureKind.deviceAttestation
      ? const CcValidationFailure(deviceNotGenuineReason)
      : const CcServerFailure(emptyResponseReason);

  /// False for failures that are expected and already handled in the UI:
  /// device attestation (App Check) failures, and any failure once the daily
  /// AI quota is exhausted (release builds; debug has no quota).
  Future<bool> _shouldReportFailure(CcAiFailure? failure) async {
    if (failure?.kind == CcAiFailureKind.deviceAttestation) return false;
    return _aiPreferences.hasUnderDailyLimit();
  }

  CcAiSchema _buildResponseSchema(String language) {
    return CcAiSchema.object(
      properties: {
        'sections': CcAiSchema.array(
          items: CcAiSchema.object(
            properties: {
              'status': const CcAiSchema.enumString(
                enumValues: ['good', 'normal', 'bad'],
                description:
                    'Tone of this section: good (positive/encouraging), '
                    'normal (neutral advice), or bad (warning/needs '
                    'attention).',
              ),
              'text': CcAiSchema.string(
                description: AiPrompts.fieldAdviceText(language),
              ),
              'highlights': const CcAiSchema.array(
                items: CcAiSchema.string(),
                maxItems: _maxHighlightsPerSection,
                description:
                    '1-$_maxHighlightsPerSection key words or phrases '
                    '(amounts, percentages, category names, key actions) '
                    'copied exactly, character for character, from the text '
                    'of this section, each at most 6 words. Empty array if '
                    'nothing stands out.',
              ),
            },
          ),
          minItems: 2,
          maxItems: 4,
          description: '2-4 distinct advice sections.',
        ),
      },
    );
  }

  /// Defensive JSON parsing — `responseSchema` constrains the shape but the
  /// raw string is still untrusted model output, so every field is
  /// validated before use and malformed entries are skipped rather than
  /// failing the whole response.
  List<AiAdviceSectionItem> _parseSections(String raw) {
    try {
      final cleaned = raw.replaceAll(RegExp(r'```json|```'), '').trim();
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map || decoded['sections'] is! List) return const [];

      final sections = <AiAdviceSectionItem>[];
      for (final item in decoded['sections'] as List) {
        if (item is! Map) continue;
        final text = item['text'];
        if (text is! String || text.trim().isEmpty) continue;
        sections.add(
          AiAdviceSectionItem(
            status: _parseStatus(item['status']),
            text: text.trim(),
            highlights: _parseHighlights(item['highlights']),
          ),
        );
      }
      return sections;
    } catch (e, stack) {
      Catcher2.reportCheckedError(e, stack);
      return const [];
    }
  }

  List<String> _parseHighlights(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map((highlight) => highlight.trim())
        .where((highlight) => highlight.isNotEmpty)
        .take(_maxHighlightsPerSection)
        .toList();
  }

  AiAdviceSectionStatus _parseStatus(Object? raw) {
    switch (raw) {
      case 'good':
        return AiAdviceSectionStatus.good;
      case 'bad':
        return AiAdviceSectionStatus.bad;
      default:
        return AiAdviceSectionStatus.normal;
    }
  }

  Future<CashFlowEntity?> _convertCashFlow(
    CashFlowEntity? cashFlow,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (cashFlow == null) return null;

    if (targetCurrency.toUpperCase() == 'VND') {
      return cashFlow;
    }

    final incomeResult = await conversionService.convertAmount(
      amount: cashFlow.income,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final expenseResult = await conversionService.convertAmount(
      amount: cashFlow.expense,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtInflowResult = await conversionService.convertAmount(
      amount: cashFlow.debtInflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtOutflowResult = await conversionService.convertAmount(
      amount: cashFlow.debtOutflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final investmentInflowResult = await conversionService.convertAmount(
      amount: cashFlow.investmentInflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final investmentOutflowResult = await conversionService.convertAmount(
      amount: cashFlow.investmentOutflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );

    return CashFlowEntity(
      income: incomeResult.tryGetSuccess() ?? cashFlow.income,
      expense: expenseResult.tryGetSuccess() ?? cashFlow.expense,
      debtInflow: debtInflowResult.tryGetSuccess() ?? cashFlow.debtInflow,
      debtOutflow: debtOutflowResult.tryGetSuccess() ?? cashFlow.debtOutflow,
      investmentInflow:
          investmentInflowResult.tryGetSuccess() ?? cashFlow.investmentInflow,
      investmentOutflow:
          investmentOutflowResult.tryGetSuccess() ?? cashFlow.investmentOutflow,
    );
  }

  Future<List<BudgetAnomalyEntity>> _convertAnomalies(
    List<BudgetAnomalyEntity> anomalies,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (anomalies.isEmpty || targetCurrency.toUpperCase() == 'VND') {
      return anomalies;
    }

    final converted = <BudgetAnomalyEntity>[];
    for (final anomaly in anomalies) {
      final thisMonthResult = await conversionService.convertAmount(
        amount: anomaly.thisMonthSpend,
        fromCurrency: 'VND',
        toCurrency: targetCurrency,
      );
      final avgResult = await conversionService.convertAmount(
        amount: anomaly.avgPrevMonths.round(),
        fromCurrency: 'VND',
        toCurrency: targetCurrency,
      );

      final convertedAnomaly = BudgetAnomalyEntity(
        budgetName: anomaly.budgetName,
        thisMonthSpend:
            thisMonthResult.tryGetSuccess() ?? anomaly.thisMonthSpend,
        avgPrevMonths:
            avgResult.tryGetSuccess()?.toDouble() ?? anomaly.avgPrevMonths,
      );
      converted.add(convertedAnomaly);
    }
    return converted;
  }

  Future<BudgetInsightsEntity?> _convertInsights(
    BudgetInsightsEntity? insights,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (insights == null) return null;

    if (targetCurrency.toUpperCase() == 'VND') {
      return insights;
    }

    final deficitAmountResult = await conversionService.convertAmount(
      amount: insights.deficitAmount,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtInflowAmountResult = await conversionService.convertAmount(
      amount: insights.debtInflowAmount,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtOutflowAmountResult = await conversionService.convertAmount(
      amount: insights.debtOutflowAmount,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );

    final convertedPacingWarnings = <BudgetPacingWarning>[];
    for (final warning in insights.pacingWarnings) {
      final suggestedResult = await conversionService.convertAmount(
        amount: warning.suggestedDailySpend,
        fromCurrency: 'VND',
        toCurrency: targetCurrency,
      );
      convertedPacingWarnings.add(
        BudgetPacingWarning(
          budgetName: warning.budgetName,
          categoryNameKey: warning.categoryNameKey,
          status: warning.status,
          daysRemaining: warning.daysRemaining,
          suggestedDailySpend:
              suggestedResult.tryGetSuccess() ?? warning.suggestedDailySpend,
        ),
      );
    }

    return BudgetInsightsEntity(
      pacingWarnings: convertedPacingWarnings,
      penaltyWarnings: insights.penaltyWarnings,
      hasDeficit: insights.hasDeficit,
      deficitAmount:
          deficitAmountResult.tryGetSuccess() ?? insights.deficitAmount,
      anomalyCount: insights.anomalyCount,
      hasInflowDebtDriven: insights.hasInflowDebtDriven,
      debtInflowAmount:
          debtInflowAmountResult.tryGetSuccess() ?? insights.debtInflowAmount,
      debtInflowPercent: insights.debtInflowPercent,
      hasOutflowDebtDriven: insights.hasOutflowDebtDriven,
      debtOutflowAmount:
          debtOutflowAmountResult.tryGetSuccess() ?? insights.debtOutflowAmount,
      debtOutflowPercent: insights.debtOutflowPercent,
    );
  }

  Future<FinancialRunwayEntity?> _convertRunway(
    FinancialRunwayEntity? runway,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (runway == null) return null;

    if (targetCurrency.toUpperCase() == 'VND') {
      return runway;
    }

    final averageExpenseResult = await conversionService.convertAmount(
      amount: runway.averageMonthlyExpense.round(),
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final fixedCostResult = await conversionService.convertAmount(
      amount: runway.fixedMonthlyCost.round(),
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );

    return FinancialRunwayEntity(
      months: runway.months,
      days: runway.days,
      message: runway.message,
      totalBalance: runway.totalBalance,
      averageMonthlyExpense:
          averageExpenseResult.tryGetSuccess()?.toDouble() ??
          runway.averageMonthlyExpense,
      fixedMonthlyCost:
          fixedCostResult.tryGetSuccess()?.toDouble() ??
          runway.fixedMonthlyCost,
      status: runway.status,
    );
  }
}
