import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:string_similarity/string_similarity.dart';

import '../suggestion/merchant_match_helper.dart';
import 'quick_entry_locale_access.dart';

const int _minCategoryQueryLength = 2;

String? matchCategoryIdFromText({
  required String text,
  required List<CategoryEntity> categories,
  required String Function(CategoryEntity) categoryLabels,
  double fuzzyThreshold = 0.4,
}) {
  final normalizedText = normalizeMerchantText(text);
  if (normalizedText.length < _minCategoryQueryLength) return null;
  if (categories.isEmpty) return null;

  for (final aliasEntry in quickEntrySortedCategoryAliases) {
    final pattern = aliasEntry.key.length <= 3
        ? RegExp('\\b${RegExp.escape(aliasEntry.key)}\\b')
        : RegExp(RegExp.escape(aliasEntry.key));

    if (pattern.hasMatch(normalizedText) &&
        categories.any((category) => category.id == aliasEntry.value)) {
      return aliasEntry.value;
    }
  }

  final normalizedLabels = {
    for (final category in categories)
      category.id: normalizeMerchantText(categoryLabels(category)),
  };

  String? bestContainmentMatch;
  int bestContainmentLength = 0;
  for (final category in categories) {
    final label = normalizedLabels[category.id]!;
    if (label.isEmpty) continue;
    if (normalizedText.contains(label) &&
        label.length > bestContainmentLength) {
      bestContainmentMatch = category.id;
      bestContainmentLength = label.length;
    }
  }
  if (bestContainmentMatch != null) return bestContainmentMatch;

  final candidateIds = categories.map((category) => category.id).toList();
  final candidateLabels = candidateIds
      .map((categoryId) => normalizedLabels[categoryId]!)
      .toList();
  final matchResult = StringSimilarity.findBestMatch(
    normalizedText,
    candidateLabels,
  );
  if (matchResult.bestMatch.rating == null ||
      matchResult.bestMatch.rating! < fuzzyThreshold) {
    return null;
  }
  return candidateIds[matchResult.bestMatchIndex];
}

String? extractLabeledFieldValue(String text, List<String> labels) {
  final originalLines = text
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (originalLines.isEmpty) return null;
  final normalizedLines = originalLines.map(stripVietnameseDiacritics).toList();

  for (final label in labels) {
    for (int i = 0; i < normalizedLines.length; i++) {
      final idx = normalizedLines[i].indexOf(label);
      if (idx == -1) continue;

      final afterLabel = idx + label.length;
      final inline = afterLabel < originalLines[i].length
          ? originalLines[i]
                .substring(afterLabel)
                .replaceFirst(RegExp(r'^\s*[:\-]\s*'), '')
                .trim()
          : '';
      if (inline.length >= 2) return inline;

      // Label and value are on separate lines on some screenshot layouts.
      if (i + 1 < originalLines.length) {
        final next = originalLines[i + 1].trim();
        if (next.length >= 2) return next;
      }
    }
  }
  return null;
}
