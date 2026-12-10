import '../suggestion/merchant_match_helper.dart';
import 'quick_entry_alias_dataset.dart';
import 'quick_entry_locale_access.dart';

int? parseVietnameseAmount(String text) {
  final normalized = stripVietnameseDiacritics(text.toLowerCase());

  // 1. Identify and temporarily mask potential address/non-amount numbers
  final addressRegex = quickEntryLocalePack.regex.addressRegex;

  // Mask address numbers with spaces to avoid them being grouped into amounts
  // e.g., "quan 1 100k" -> "       100k"
  final amountCleanedText = normalized.replaceAllMapped(addressRegex, (match) {
    return ' ' * match.group(0)!.length;
  });

  // 2. Collect all valid amounts from the masked text
  final matches = quickEntryAmountPattern
      .allMatches(amountCleanedText)
      .toList();
  if (matches.isEmpty) return null;

  final amounts = <int>[];
  for (final match in matches) {
    final numeric = match.group(1)!;
    final unit = match.group(2);
    final digitsOnly = numeric.replaceAll(RegExp('[., ]'), '');
    var value = int.tryParse(digitsOnly);

    if (value != null) {
      if (unit != null) {
        final multiplier = quickEntryAmountUnitMultipliers[unit.toLowerCase()];
        if (multiplier != null && multiplier > 1) {
          value *= multiplier;
        }
      }
      // Use 1 billion constant indirectly via dataset or hardcoded threshold check
      if (value >= QuickEntryAliasDataset.minPlausibleAmount &&
          value < QuickEntryAliasDataset.maxLocalTotalAmount) {
        amounts.add(value);
      }
    }
  }

  if (amounts.isEmpty) return null;

  // 3. Check for explicit "Total" keywords in the text
  final totalKeywords = quickEntryLocalePack.regex.totalKeywords;

  final hasTotalKeyword = totalKeywords.hasMatch(normalized);

  if (hasTotalKeyword) {
    // If multiple amounts exist on a line with a total keyword, take the last one on that line.
    final lines = normalized.split('\n');
    for (int i = lines.length - 1; i >= 0; i--) {
      if (totalKeywords.hasMatch(lines[i])) {
        // Use masked text for matches within the line to avoid address numbers
        final lineText = amountCleanedText.split('\n')[i];
        final lineMatches = quickEntryAmountPattern
            .allMatches(lineText)
            .toList();
        if (lineMatches.isNotEmpty) {
          final numeric = lineMatches.last.group(1)!;
          final unit = lineMatches.last.group(2);
          final digitsOnly = numeric.replaceAll(RegExp('[., ]'), '');
          var value = int.tryParse(digitsOnly);
          if (value != null) {
            if (unit != null) {
              final multiplier =
                  quickEntryAmountUnitMultipliers[unit.toLowerCase()];
              if (multiplier != null && multiplier > 1) {
                value *= multiplier;
              }
            }
            if (value >= QuickEntryAliasDataset.minPlausibleAmount)
              return value;
          }
        }
      }
    }
    // Fallback: take the last large amount in the entire text
    return amounts.last;
  }

  // 4. Fallback: prefer the last amount with an explicit unit (like 'k' or 'tr')
  RegExpMatch? lastWithUnit;
  for (final match in matches) {
    if (match.group(2) != null) lastWithUnit = match;
  }

  if (lastWithUnit != null) {
    final numeric = lastWithUnit.group(1)!;
    final unit = lastWithUnit.group(2)!;
    final digitsOnly = numeric.replaceAll(RegExp('[., ]'), '');
    final value = int.tryParse(digitsOnly);
    if (value != null) {
      final multiplier =
          quickEntryAmountUnitMultipliers[unit.toLowerCase()] ?? 1;
      return value * multiplier;
    }
  }

  return amounts.last;
}
