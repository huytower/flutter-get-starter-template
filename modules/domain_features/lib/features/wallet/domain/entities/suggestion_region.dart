/// The market whose names the app suggests (e.g. investment names). It follows
/// where the user's money is, not the UI language.
enum SuggestionRegion {
  vn,
  global,
  kr,
  jp,
  cn;

  /// The region the user is in, from what the app tracks:
  /// 1. a currency without a market of its own (USD, EUR) — the book is kept
  ///    in an international currency, so the names are international whatever
  ///    country the device is in;
  /// 2. the currency the user **chose** ([hasChosenCurrency]) — an explicit
  ///    confirmation;
  /// 3. otherwise the detected country (GPS or device locale);
  /// 4. otherwise the book currency.
  /// Anything without its own list (other countries) is [global].
  static SuggestionRegion resolve({
    required String? currencyCode,
    required bool hasChosenCurrency,
    required String? countryCode,
  }) {
    final byCurrency = _byCurrency[currencyCode?.trim().toUpperCase()];
    if (byCurrency == global) return global;
    if (hasChosenCurrency && byCurrency != null) return byCurrency;
    final country = countryCode?.trim().toUpperCase();
    if (country != null && country.isNotEmpty) {
      return _byCountry[country] ?? global;
    }
    return byCurrency ?? global;
  }

  static const Map<String, SuggestionRegion> _byCurrency = {
    'VND': vn,
    'KRW': kr,
    'JPY': jp,
    'CNY': cn,
    'USD': global,
    'EUR': global,
  };

  static const Map<String, SuggestionRegion> _byCountry = {
    'VN': vn,
    'KR': kr,
    'JP': jp,
    'CN': cn,
  };
}
