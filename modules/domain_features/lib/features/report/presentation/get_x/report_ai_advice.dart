import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:message/export_message.dart';

import '../../../../core/ai/ai_advice_cache_datasource.dart';
import '../../../../core/ai/ai_fallback_preference_datasource.dart';
import '../../../../core/constant/currency_constants.dart';
import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../profile/presentation/widgets/ai_consent_sheet.dart';
import '../../domain/entities/ai_advice_entity.dart';
import '../../domain/usecases/generate_ai_financial_advice_usecase.dart';

/// What one attempt to get AI advice came to: the [advice] to show (fresh, or
/// the last cached one as a fallback), an [errorKey] to show, and whether the
/// advice is [isFresh] (new or cache-hit for this data), so the page scrolls to it.
class ReportAiAdviceResult {
  const ReportAiAdviceResult({
    this.advice,
    this.errorKey,
    this.isFresh = false,
  });

  final AiAdviceEntity? advice;
  final String? errorKey;
  final bool isFresh;
}

/// Gets the report's AI advice: the cached advice for the same data if there
/// is one, otherwise asks for consent, spends one of the daily calls and calls
/// the model, falling back to the last cached advice when that fails.
@injectable
class ReportAiAdvice {
  ReportAiAdvice(
    this._generate,
    this._conversionService,
    this._analytics,
    this._cache,
    this.preferences,
  );

  final GenerateAiFinancialAdviceUseCase _generate;
  final CurrencyConversionService _conversionService;
  final CcAnalytics _analytics;
  final AiAdviceCacheDataSource _cache;

  /// The user's AI consent and daily-call allowance.
  final AiFallbackPreferenceDataSource preferences;

  /// The cached advice for exactly these [transactions], if any.
  Future<AiAdviceEntity?> cachedFor(List<TransactionEntity> transactions) {
    return _cache.getCachedAdvice(
      fingerprint: _cache.computeFingerprint(transactions),
      targetCurrency: CurrencyConstants.currentPrimaryCurrency,
      languageCode: _languageCode(),
    );
  }

  Future<ReportAiAdviceResult> generate(
    BuildContext context, {
    required List<TransactionEntity> transactions,
  }) async {
    _analytics.logEvent(name: 'click_generate_ai_advice');
    final targetCurrency = CurrencyConstants.currentPrimaryCurrency;
    final languageCode = _languageCode(context);
    final fingerprint = _cache.computeFingerprint(transactions);

    final cachedResult = await _cache.getCachedAdvice(
      fingerprint: fingerprint,
      targetCurrency: targetCurrency,
      languageCode: languageCode,
    );
    if (cachedResult != null) {
      return ReportAiAdviceResult(advice: cachedResult, isFresh: true);
    }

    // The advice sends this month's totals to Gemini: ask for consent first.
    if (!context.mounted ||
        !await AiConsentSheet.ensure(context, preferences)) {
      return const ReportAiAdviceResult(
        errorKey: PrjLocaleKeys.report_ai_advice_gemini_disabled,
      );
    }
    if (!await preferences.tryConsumeDailyCall()) {
      return ReportAiAdviceResult(
        errorKey: PrjLocaleKeys.report_ai_advice_daily_limit_reached,
        advice: await _cache.getLastCachedAdvice(languageCode: languageCode),
      );
    }

    final outcome = await _generate.call(
      targetCurrency: targetCurrency,
      conversionService: _conversionService,
      languageCode: languageCode,
    );

    final advice = outcome.tryGetSuccess();
    if (advice == null) {
      _analytics.logEvent(name: 'ai_advice_failed');
      final failure = outcome.tryGetError();
      if (failure is CcValidationFailure &&
          failure.message ==
              GenerateAiFinancialAdviceUseCase.deviceNotGenuineReason) {
        return const ReportAiAdviceResult(
          errorKey: PrjLocaleKeys.quick_entry_device_not_genuine,
        );
      }
      final previousCached = await _cache.getLastCachedAdvice(
        languageCode: languageCode,
      );
      return previousCached != null
          ? ReportAiAdviceResult(advice: previousCached)
          : const ReportAiAdviceResult(
              errorKey: PrjLocaleKeys.report_ai_advice_generate_failed,
            );
    }

    _analytics.logEvent(name: 'ai_advice_success');
    await _cache.saveAdvice(
      advice: advice,
      fingerprint: fingerprint,
      targetCurrency: targetCurrency,
      languageCode: languageCode,
    );
    return ReportAiAdviceResult(advice: advice, isFresh: true);
  }

  String _languageCode([BuildContext? context]) {
    final resolved = context ?? Get.context;
    final code = resolved == null
        ? null
        : el.EasyLocalization.of(resolved)?.locale.languageCode;
    return (code ?? PrjLocalization.fallbackLocale.languageCode).toLowerCase();
  }
}
