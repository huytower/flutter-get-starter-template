import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';

import '../../features/transaction/domain/entities/parsed_transaction_entity.dart';
import '../suggestion/merchant_match_helper.dart';
import 'quick_entry_amount_parser.dart';
import 'quick_entry_category_matcher.dart';
import 'quick_entry_locale_access.dart';
import 'quick_entry_regex_dataset.dart';
import 'quick_entry_text_cleaner.dart';

export '../../features/transaction/domain/entities/parsed_transaction_entity.dart';
export 'quick_entry_amount_parser.dart';
export 'quick_entry_bill_items.dart';
export 'quick_entry_category_matcher.dart';
export 'quick_entry_intent_detector.dart';
export 'quick_entry_text_cleaner.dart';

ParsedTransactionEntity parseQuickEntryTextLocally({
  required String text,
  required List<CategoryEntity> categories,
  required String Function(CategoryEntity) categoryLabels,
  List<WalletEntity>? wallets,
}) {
  // Clean noise first
  final cleaned = stripInvoiceNumbers(stripPhoneNumbers(text));
  final normalized = stripVietnameseDiacritics(cleaned.toLowerCase());
  DateTime date = DateTime.now();
  String residual = normalized;

  // 1. Extract Amount and remove from residual
  final amountMatch = quickEntryAmountPattern.firstMatch(normalized);
  if (amountMatch != null) {
    residual = residual.replaceFirst(amountMatch.group(0)!, '');
  }

  // 2. Extract Date and remove from residual
  // 2a. Slash/Dash date patterns: "20/08", "20-08-2026"
  final slashDateMatch = QuickEntryRegexDataset.slashDateRegex.firstMatch(
    normalized,
  );
  if (slashDateMatch != null) {
    final day = int.tryParse(slashDateMatch.group(1) ?? '');
    final month = int.tryParse(slashDateMatch.group(2) ?? '');
    final yearStr = slashDateMatch.group(3);

    if (day != null && month != null) {
      int year = date.year;
      if (yearStr != null) {
        final y = int.tryParse(yearStr);
        if (y != null) {
          year = y < 100 ? 2000 + y : y;
        }
      }

      try {
        date = DateTime(year, month, day);
      } catch (_) {}
    }
    residual = residual.replaceFirst(slashDateMatch.group(0)!, '');
  } else {
    // 2b. Specific Vietnamese date patterns: "ngay 20", "ngay 20 thang 8", "ngay 20 thang nay"
    final vnDateMatch = QuickEntryRegexDataset.vnDateRegex.firstMatch(
      normalized,
    );
    if (vnDateMatch != null) {
      final day = int.tryParse(vnDateMatch.group(1) ?? '');
      final monthStr = vnDateMatch.group(2);

      if (day != null && day >= 1 && day <= 31) {
        int month = date.month;
        int year = date.year;

        if (monthStr != null && monthStr != 'nay') {
          final m = int.tryParse(monthStr);
          if (m != null && m >= 1 && m <= 12) {
            month = m;
          }
        }

        try {
          final potentialDate = DateTime(year, month, day);
          // If the date is in the future, it's likely previous month/year
          if (potentialDate.isAfter(DateTime.now())) {
            date = DateTime(year, month - 1, day);
          } else {
            date = potentialDate;
          }
        } catch (_) {}
      }
      residual = residual.replaceFirst(vnDateMatch.group(0)!, '');
    } else {
      // 2c. Relative date offsets: "hom qua", "today", etc.
      final dateOffsets = quickEntryLocalePack.dateRelativeOffsets;
      for (final offsetEntry in dateOffsets.entries) {
        if (normalized.contains(offsetEntry.key)) {
          date = date.subtract(Duration(days: offsetEntry.value));
          residual = residual.replaceFirst(offsetEntry.key, '');
          break;
        }
      }
    }
  }

  final hasOcrText = text.contains('\n');

  String? matchedCategoryId;
  if (!hasOcrText) {
    // Use word boundaries for short aliases to avoid partial matches
    for (final aliasEntry in quickEntrySortedCategoryAliases) {
      final pattern = aliasEntry.key.length <= 3
          ? RegExp('\\b${RegExp.escape(aliasEntry.key)}\\b')
          : RegExp(RegExp.escape(aliasEntry.key));

      if (pattern.hasMatch(normalized) &&
          categories.any((category) => category.id == aliasEntry.value)) {
        matchedCategoryId = aliasEntry.value;
        residual = residual.replaceFirst(aliasEntry.key, '');
        break;
      }
    }

    // 4. Fallback category matching if not found by alias
    matchedCategoryId ??= matchCategoryIdFromText(
      text: text,
      categories: categories,
      categoryLabels: categoryLabels,
    );
  }

  // 4b. Match Wallet (Source/Receiving)
  String? matchedWalletId;
  if (wallets != null && wallets.isNotEmpty) {
    for (final wallet in wallets) {
      final keywords = quickEntryLocalePack.walletKeywords[wallet.type];
      if (keywords != null) {
        for (final keyword in keywords) {
          if (normalized.contains(keyword)) {
            matchedWalletId = wallet.id;
            break;
          }
        }
      }
      if (matchedWalletId != null) break;

      // Fallback: match by wallet name (normalized)
      final name = stripVietnameseDiacritics(wallet.name.toLowerCase());
      if (normalized.contains(name)) {
        matchedWalletId = wallet.id;
        break;
      }
    }
  }

  // 5. Remove Intent roots and directional verbs from residual
  for (final rootKeywords in quickEntryLocalePack.intentRoots.values) {
    for (final keyword in rootKeywords) {
      residual = residual.replaceFirst(keyword, '');
    }
  }
  for (final verb in quickEntryLocalePack.directionalVerbs.keys) {
    residual = residual.replaceFirst(verb, '');
  }

  // 6. Clean up residual text to get the final note
  // Remove common filler words and extra spaces/punctuation
  final residualNote = residual
      .replaceAll(RegExp(r'[.,\-–()]'), ' ')
      .split(' ')
      .where(
        (s) =>
            s.isNotEmpty &&
            (s.length > 1 || RegExp(r'\d').hasMatch(s)) &&
            !quickEntryLocalePack.noteFillerWords.contains(s),
      )
      .join(' ')
      .trim();

  String? finalNote = hasOcrText
      ? extractLabeledFieldValue(text, quickEntryLocalePack.noteFieldLabels)
      : (residualNote.isEmpty ? null : residualNote);
  if (hasOcrText) {
    final labeledCategoryText = extractLabeledFieldValue(
      text,
      quickEntryLocalePack.categoryFieldLabels,
    );
    if (labeledCategoryText != null) {
      matchedCategoryId = matchCategoryIdFromText(
        text: labeledCategoryText,
        categories: categories,
        categoryLabels: categoryLabels,
      );
    }
  }

  return ParsedTransactionEntity(
    amount: parseVietnameseAmount(cleaned),
    categoryId: matchedCategoryId,
    walletId: matchedWalletId,
    date: date,
    note: finalNote,
  );
}
