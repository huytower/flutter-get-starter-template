part of 'profile_local_datasource.dart';

extension _ProfileCurrencyRefinement on ProfileLocalDataSource {
  Future<void> _doRefineCurrencyFromGps() async {
    if (!await _hasConnection()) {
      _hasRefinedGps = false;
      return;
    }
    final storage = PrjAppStorage.instance;
    if (storage.currencySelectionSource != CurrencySelectionSources.detected)
      return;
    final owner = storage.financialDataOwnerId;
    try {
      final suggestion = await _detectFromGps().timeout(_gpsTimeout);

      if (storage.currencySelectionSource !=
          CurrencySelectionSources.detected) {
        return;
      }

      final code = CurrencyConstants.validateCurrencyCode(
        suggestion.currencyCode,
      );
      final currencyChanged = code != storage.currencyCode;

      if (!currencyChanged &&
          suggestion.countryCode == storage.currencyDetectionCountryCode) {
        return;
      }

      if (currencyChanged &&
          !await _canUseCurrency(
            storage.currencyCode ?? CurrencyConstants.usd,
            code,
          ))
        return;
      if (storage.financialDataOwnerId != owner ||
          storage.currencySelectionSource != CurrencySelectionSources.detected)
        return;
      storage.currencyCode = code;
      storage.currencyDetectionCountryCode = suggestion.countryCode;
      await storage.save();

      if (currencyChanged) {
        CurrencyConstants.onCurrencyChanged.value++;
      }
      CurrencyConstants.onRegionalSettingsChanged.value++;
    } on TimeoutException catch (e) {
      'Regional settings save timed out: $e'.Log('ProfileLocalDataSource');
    } catch (_) {}
  }

  Future<void> _onGpsPositionUpdated() async {
    final pos = _location.lastPosition.value;
    if (pos == null || !await _hasConnection()) return;

    final storage = PrjAppStorage.instance;
    if (storage.currencySelectionSource != CurrencySelectionSources.detected) {
      return;
    }

    try {
      final isoCountryCode = await _location.countryCodeAt(pos);
      if (isoCountryCode == null ||
          !CurrencyCatalog.countryCodeToCurrency.containsKey(isoCountryCode)) {
        return;
      }

      final currency = CurrencyCatalog.countryCodeToCurrency[isoCountryCode]!;
      final code = CurrencyConstants.validateCurrencyCode(currency);
      final currencyChanged = code != storage.currencyCode;

      if (!currencyChanged &&
          isoCountryCode == storage.currencyDetectionCountryCode) {
        return;
      }

      if (currencyChanged &&
          !await _canUseCurrency(
            storage.currencyCode ?? CurrencyConstants.usd,
            code,
          ))
        return;
      storage.currencyCode = code;
      storage.currencyDetectionCountryCode = isoCountryCode;
      await storage.save();

      if (currencyChanged) {
        CurrencyConstants.onCurrencyChanged.value++;
      }
      CurrencyConstants.onRegionalSettingsChanged.value++;
    } catch (_) {}
  }
}
