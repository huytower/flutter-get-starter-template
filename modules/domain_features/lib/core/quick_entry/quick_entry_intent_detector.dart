import 'package:cc_sdk/export_cc_sdk.dart';

import '../suggestion/merchant_match_helper.dart';
import 'quick_entry_intent.dart';
import 'quick_entry_locale_access.dart';

QuickEntryIntent? detectQuickEntryIntent(String text) {
  final normalized = stripVietnameseDiacritics(text.toLowerCase());

  // 1. Check for high-priority root intents (e.g., "đầu tư", "income")
  for (final entry in quickEntryLocalePack.intentRoots.entries) {
    for (final keyword in entry.value) {
      if (normalized.contains(keyword)) {
        '[AI_PARSING] [LOCAL] 🎯 Intent root matched: "$keyword" -> ${entry.key}'
            .Log('QuickEntryParserHelper');
        return entry.key;
      }
    }
  }

  // 2. Identify the primary direction of the action (Inflow vs. Outflow)
  QuickEntryIntent? detectedDirection;
  String? matchedVerb;
  for (final verbEntry in quickEntryLocalePack.directionalVerbs.entries) {
    if (normalized.contains(verbEntry.key)) {
      detectedDirection = verbEntry.value;
      matchedVerb = verbEntry.key;
      // Continue to find the longest matching verb (e.g., "cho vay" vs. "vay")
    }
  }
  if (detectedDirection != null) {
    '[AI_PARSING] [LOCAL] 🎯 Direction matched: "$matchedVerb" -> $detectedDirection'
        .Log('QuickEntryParserHelper');
  }

  // 3. Category Hint Detection: If no explicit direction or root is found,
  // check if any category-specific keywords are present (e.g., "luong", "lam them").
  if (detectedDirection == null) {
    for (final aliasEntry in quickEntrySortedCategoryAliases) {
      final pattern = aliasEntry.key.length <= 3
          ? RegExp('\\b${RegExp.escape(aliasEntry.key)}\\b')
          : RegExp(RegExp.escape(aliasEntry.key));

      if (pattern.hasMatch(normalized)) {
        final catId = aliasEntry.value;
        final QuickEntryIntent? hint;
        if (catId.startsWith('inv')) {
          hint = QuickEntryIntent.investment;
        } else if (catId.startsWith('i')) {
          hint = QuickEntryIntent.income;
        } else if (catId == 'd6' || catId == 'd8') {
          hint = QuickEntryIntent.lend;
        } else if (catId.startsWith('d')) {
          hint = QuickEntryIntent.debt;
        } else if (catId.startsWith('c')) {
          hint = QuickEntryIntent.expense;
        } else {
          hint = null;
        }

        if (hint != null) {
          '[AI_PARSING] [LOCAL] 💡 Category hint detected: "${aliasEntry.key}" ($catId) -> $hint'
              .Log('QuickEntryParserHelper');
          return hint;
        }
      }
    }
  }

  // 4. Smart Intent Override: If "mua" (buy) is followed by an investment category,
  // it's likely an investment contribution, not a personal expense.
  if (detectedDirection == QuickEntryIntent.expense &&
      normalized.contains('mua')) {
    for (final keyword in quickEntryLocalePack.categoryKeywords.entries) {
      if (normalized.contains(keyword.key) && keyword.value.startsWith('inv')) {
        '[AI_PARSING] [LOCAL] 🔄 Smart override: "mua" + investment category -> investment'
            .Log('QuickEntryParserHelper');
        return QuickEntryIntent.investment;
      }
    }
  }

  // 4b. Smart Intent Override (Inflow): If an inflow verb (income) is detected
  // alongside an investment or lend category, it's likely a return/collection.
  if (detectedDirection == QuickEntryIntent.income) {
    for (final keyword in quickEntryLocalePack.categoryKeywords.entries) {
      if (normalized.contains(keyword.key)) {
        if (keyword.value.startsWith('inv')) {
          '[AI_PARSING] [LOCAL] 🔄 Smart override: "inflow" + investment category -> investment'
              .Log('QuickEntryParserHelper');
          return QuickEntryIntent.investment;
        } else if (keyword.value == 'd6' || keyword.value == 'd8') {
          '[AI_PARSING] [LOCAL] 🔄 Smart override: "inflow" + lend category -> lend'
              .Log('QuickEntryParserHelper');
          return QuickEntryIntent.lend;
        }
      }
    }
  }

  // 5. Resolve ambiguous contexts (like "lì xì" or "vay")
  for (final contextEntry in quickEntryLocalePack.ambiguousContexts.entries) {
    final pattern = contextEntry.key.length <= 2
        ? RegExp('\\b${RegExp.escape(contextEntry.key)}\\b')
        : RegExp(RegExp.escape(contextEntry.key));

    if (pattern.hasMatch(normalized)) {
      if (detectedDirection == null) {
        final result = contextEntry.value['default']!;
        '[AI_PARSING] [LOCAL] 🎯 Ambiguous context (default): "${contextEntry.key}" -> $result'
            .Log('QuickEntryParserHelper');
        return result;
      }

      final hasInflow =
          detectedDirection == QuickEntryIntent.income ||
          detectedDirection == QuickEntryIntent.debt;

      final result = hasInflow
          ? contextEntry.value['inflow']!
          : contextEntry.value['outflow']!;

      '[AI_PARSING] [LOCAL] 🎯 Ambiguous context resolved: "${contextEntry.key}" (direction: $detectedDirection) -> $result'
          .Log('QuickEntryParserHelper');
      return result;
    }
  }

  // Final fallback to the detected direction
  return detectedDirection;
}
