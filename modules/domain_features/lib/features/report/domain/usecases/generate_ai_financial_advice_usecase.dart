import 'package:catcher_2/catcher_2.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../../core/ai/ai_advice_prompts.dart';
import '../../../../core/ai/ai_fallback_preference_datasource.dart';
import '../../../../core/ai/ai_language.dart';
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
import 'ai_advice_currency_converter.dart';
import 'ai_advice_response_parser.dart';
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

    final convertedCashFlow = await AiAdviceCurrencyConverter.cashFlow(
      cashFlow,
      targetCurrency,
      conversionService,
    );
    final convertedAnomalies = await AiAdviceCurrencyConverter.anomalies(
      anomalies ?? const [],
      targetCurrency,
      conversionService,
    );
    final convertedInsights = await AiAdviceCurrencyConverter.insights(
      insights,
      targetCurrency,
      conversionService,
    );
    final convertedRunway = await AiAdviceCurrencyConverter.runway(
      runway,
      targetCurrency,
      conversionService,
    );

    final language = AiLanguage.nameOf(languageCode);
    final prompt = AiAdvicePrompts.financialAdvice(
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
        responseSchema: AiAdviceResponseParser.schema(language),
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
        return Error(failureFor(failure));
      }

      final sections = AiAdviceResponseParser.parseSections(raw);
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
}
