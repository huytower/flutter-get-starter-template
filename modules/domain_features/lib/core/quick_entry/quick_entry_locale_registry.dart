import 'package:intl/intl.dart';

import '../constant/currency_codes.dart';
import '../constant/currency_constants.dart';
import 'quick_entry_locale_pack.dart';

/// Single access point for language-sensitive local quick-entry content.
abstract final class QuickEntryLocaleRegistry {
  QuickEntryLocaleRegistry._();

  static final QuickEntryLocalePack _vietnamese =
      QuickEntryLocalePack.vietnamese();

  /// Supported app regions. Packs without converted content intentionally fall
  /// back to Vietnamese until their region-specific dataset is added.
  static const supportedLanguageCodes = {'vi', 'en', 'ko', 'ja', 'zh'};

  /// App languages the on-device parser reads. Its one dataset is the
  /// Vietnamese one, which also carries the English words Vietnamese users
  /// type ("coffee", "taxi", "salary").
  static const localParsingLanguageCodes = {'vi', 'en'};

  /// Currencies the on-device amount rules fit: units such as k / tr / tỷ,
  /// `.` and `,` read as thousands separators, and a minimum plausible amount
  /// sized for đồng. In any other currency they would misread "4.50" or
  /// drop "$5", so the cloud AI parses instead.
  static const localParsingCurrencyCodes = {CurrencyCodes.vnd};

  static QuickEntryLocalePack get current {
    return byLanguageCode(_currentLanguageCode);
  }

  static String get _currentLanguageCode =>
      Intl.getCurrentLocale().split('_').first.toLowerCase();

  /// Whether the on-device parser (amounts, categories, tab intents) applies
  /// to [languageCode] (default: the current locale) and [currencyCode]
  /// (default: the primary currency). Elsewhere local parsing stays silent
  /// and only the cloud AI parses.
  static bool supportsLocalParsing({
    String? languageCode,
    String? currencyCode,
  }) {
    final language = (languageCode ?? _currentLanguageCode).toLowerCase();
    final currency = (currencyCode ?? CurrencyConstants.currentPrimaryCurrency)
        .toUpperCase();
    return localParsingLanguageCodes.contains(language) &&
        localParsingCurrencyCodes.contains(currency);
  }

  static QuickEntryLocalePack byLanguageCode(String? languageCode) {
    // Every language reads the Vietnamese dataset; callers check
    // [supportsLocalParsing] before relying on it.
    switch (languageCode?.toLowerCase()) {
      case 'vi':
      case 'en':
      case 'ko':
      case 'ja':
      case 'zh':
      default:
        return _vietnamese;
    }
  }
}
