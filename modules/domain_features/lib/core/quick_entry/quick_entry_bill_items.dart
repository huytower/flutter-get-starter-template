import 'package:cc_sdk/export_cc_sdk.dart';

import '../suggestion/merchant_match_helper.dart';
import 'quick_entry_alias_dataset.dart';
import 'quick_entry_locale_access.dart';
import 'quick_entry_text_cleaner.dart';

/// Identifies likely line items (name + price) in a bill OCR string.
List<({String name, int price})> extractItemsFromText(String text) {
  final cleaned = stripInvoiceNumbers(stripPhoneNumbers(text));
  final lines = cleaned
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  final items = <({String name, int price})>[];
  final amountPattern = quickEntryLocalePack.regex.lineItemAmountPattern;

  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    final match = amountPattern.allMatches(line).lastOrNull;
    if (match == null) continue;

    final numeric = match.group(1)!;
    final unit = match.group(2);
    final digitsOnly = numeric.replaceAll(RegExp('[., ]'), '');
    var value = int.tryParse(digitsOnly);

    if (value == null ||
        value < QuickEntryAliasDataset.minPlausibleAmount ||
        value > QuickEntryAliasDataset.maxLineItemAmount)
      continue;

    if (unit != null) {
      final multiplier = quickEntryAmountUnitMultipliers[unit.toLowerCase()];
      if (multiplier != null && multiplier > 1) {
        value *= multiplier;
      }
    }

    // Item name is usually on the same line or previous line
    var name = line.substring(0, match.start).trim();
    if (name.length < 3 && i > 0) {
      name = lines[i - 1];
    }

    // Clean name from quantities or separators
    name = name
        .replaceAll(RegExp(r'^\d+\s*'), '') // Remove leading quantity
        .replaceAll(RegExp(r'[|:;]'), '')
        .trim();

    // Ignore items that are just punctuation or repeated zeros (OCR artifacts)
    final hasNoise =
        name.isEmpty ||
        quickEntryLocalePack.regex.ocrNoisePattern.hasMatch(name) ||
        name.length < 2;

    if (!hasNoise && !_hasStopWord(name)) {
      items.add((name: name, price: value));
    }
  }

  return items;
}

bool _hasStopWord(String text) {
  final lower = stripVietnameseDiacritics(text.toLowerCase());
  return quickEntryLocalePack.billStopWords.any(
    (s) => lower.startsWith(s) || lower.endsWith(s),
  );
}

/// Summarizes extracted items into a single string for the note field.
String summarizeBillItems(List<({String name, int price})> items) {
  if (items.isEmpty) return '';
  return items
      .map((it) {
        final priceK = (it.price / 1000).toStringAsFixed(0);
        return '${it.name} (${priceK}k)';
      })
      .join(', ');
}
