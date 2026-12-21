part of 'report_controller.dart';

extension _ReportAdviceActions on ReportController {
  Future<void> _generateAdvice(BuildContext context) async {
    final epoch = _accountEpoch;
    _advice.logEvent(name: 'click_generate_ai_advice');
    if (!userLevel.status.hasVip) return;

    if (hasGeneratingAdvice.value) return;
    hasGeneratingAdvice.value = true;
    aiAdviceErrorKey.value = null;

    final targetCurrency = CurrencyConstants.currentPrimaryCurrency;
    final languageCode = _currentLanguageCode(context);
    final cacheDs = _advice.cache;
    final fingerprint = cacheDs.computeFingerprint(dailyListTransactions);

    final cachedResult = await cacheDs.getCachedAdvice(
      fingerprint: fingerprint,
      targetCurrency: targetCurrency,
      languageCode: languageCode,
    );
    if (epoch != _accountEpoch) return;
    if (cachedResult != null) {
      if (isClosed || epoch != _accountEpoch) return;
      hasGeneratingAdvice.value = false;
      aiAdvice.value = cachedResult;
      scrollToAiAdvice();
      return;
    }

    // The advice sends this month's totals to Gemini: ask for consent first.
    if (!context.mounted ||
        !await AiConsentSheet.ensure(context, aiPreferences)) {
      if (isClosed || epoch != _accountEpoch) return;
      hasGeneratingAdvice.value = false;
      aiAdviceErrorKey.value = PrjLocaleKeys.report_ai_advice_gemini_disabled;
      return;
    }
    if (!await aiPreferences.tryConsumeDailyCall()) {
      if (isClosed || epoch != _accountEpoch) return;
      hasGeneratingAdvice.value = false;
      aiAdviceErrorKey.value =
          PrjLocaleKeys.report_ai_advice_daily_limit_reached;
      final previousCached = await cacheDs.getLastCachedAdvice(
        languageCode: languageCode,
      );
      if (epoch != _accountEpoch) return;
      if (previousCached != null) {
        aiAdvice.value = previousCached;
      }
      return;
    }

    final outcome = await _advice.generate(
      targetCurrency: targetCurrency,
      conversionService: _conversionService,
      languageCode: languageCode,
    );
    if (isClosed || epoch != _accountEpoch) return;
    hasGeneratingAdvice.value = false;

    final advice = outcome.tryGetSuccess();
    if (advice == null) {
      _advice.logEvent(name: 'ai_advice_failed');
      final failure = outcome.tryGetError();
      if (failure is CcValidationFailure &&
          failure.message ==
              GenerateAiFinancialAdviceUseCase.deviceNotGenuineReason) {
        aiAdviceErrorKey.value = PrjLocaleKeys.quick_entry_device_not_genuine;
        return;
      }
      final previousCached = await cacheDs.getLastCachedAdvice(
        languageCode: languageCode,
      );
      if (epoch != _accountEpoch) return;
      if (previousCached != null) {
        aiAdvice.value = previousCached;
      } else {
        aiAdviceErrorKey.value = PrjLocaleKeys.report_ai_advice_generate_failed;
      }
      return;
    }

    _advice.logEvent(name: 'ai_advice_success');

    aiAdvice.value = advice;
    scrollToAiAdvice();
    await cacheDs.saveAdvice(
      advice: advice,
      fingerprint: fingerprint,
      targetCurrency: targetCurrency,
      languageCode: languageCode,
    );
  }

  Future<void> _loadCachedAdviceIfAvailable() async {
    final epoch = _accountEpoch;
    if (!userLevel.status.hasVip) return;
    final cacheDs = _advice.cache;
    final fingerprint = cacheDs.computeFingerprint(dailyListTransactions);
    final targetCurrency = CurrencyConstants.currentPrimaryCurrency;
    final cached = await cacheDs.getCachedAdvice(
      fingerprint: fingerprint,
      targetCurrency: targetCurrency,
      languageCode: _currentLanguageCode(),
    );
    if (cached != null && !isClosed && epoch == _accountEpoch) {
      aiAdvice.value = cached;
    }
  }

  String _currentLanguageCode([BuildContext? context]) {
    final resolved = context ?? Get.context;
    final code = resolved == null
        ? null
        : el.EasyLocalization.of(resolved)?.locale.languageCode;
    return (code ?? PrjLocalization.fallbackLocale.languageCode).toLowerCase();
  }
}
