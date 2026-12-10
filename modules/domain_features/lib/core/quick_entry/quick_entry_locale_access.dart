import 'quick_entry_locale_pack.dart';
import 'quick_entry_locale_registry.dart';

/// The locale pack the quick-entry parser is currently reading its keywords,
/// patterns and aliases from.
QuickEntryLocalePack get quickEntryLocalePack =>
    QuickEntryLocaleRegistry.current;

Map<String, int> get quickEntryAmountUnitMultipliers =>
    quickEntryLocalePack.amountUnitMultipliers;

RegExp get quickEntryAmountPattern => quickEntryLocalePack.regex.amountPattern;

Map<String, String> get quickEntryCategoryKeywordAliases =>
    quickEntryLocalePack.categoryKeywords;

/// Category keywords, longest first, so a longer phrase wins over a word it
/// contains.
List<MapEntry<String, String>> get quickEntrySortedCategoryAliases =>
    quickEntryCategoryKeywordAliases.entries.toList()
      ..sort((a, b) => b.key.length.compareTo(a.key.length));
