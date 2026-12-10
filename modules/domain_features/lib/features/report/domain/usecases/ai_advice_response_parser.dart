import 'dart:convert';

import 'package:catcher_2/catcher_2.dart';
import 'package:cc_sdk/export_cc_sdk.dart';

import '../../../../core/ai/ai_advice_prompts.dart';
import '../entities/ai_advice_entity.dart';

/// The JSON schema the advice model must answer in, and the defensive reading
/// of its answer.
class AiAdviceResponseParser {
  const AiAdviceResponseParser._();

  static const int _maxHighlightsPerSection = 3;

  static CcAiSchema schema(String language) {
    return CcAiSchema.object(
      properties: {
        'sections': CcAiSchema.array(
          items: CcAiSchema.object(
            properties: {
              'status': const CcAiSchema.enumString(
                enumValues: ['good', 'normal', 'bad'],
                description:
                    'Tone of this section: good (positive/encouraging), '
                    'normal (neutral advice), or bad (warning/needs '
                    'attention).',
              ),
              'text': CcAiSchema.string(
                description: AiAdvicePrompts.fieldAdviceText(language),
              ),
              'highlights': const CcAiSchema.array(
                items: CcAiSchema.string(),
                maxItems: _maxHighlightsPerSection,
                description:
                    '1-$_maxHighlightsPerSection key words or phrases '
                    '(amounts, percentages, category names, key actions) '
                    'copied exactly, character for character, from the text '
                    'of this section, each at most 6 words. Empty array if '
                    'nothing stands out.',
              ),
            },
          ),
          minItems: 2,
          maxItems: 4,
          description: '2-4 distinct advice sections.',
        ),
      },
    );
  }

  /// Defensive JSON parsing — `responseSchema` constrains the shape but the
  /// raw string is still untrusted model output, so every field is
  /// validated before use and malformed entries are skipped rather than
  /// failing the whole response.
  static List<AiAdviceSectionItem> parseSections(String raw) {
    try {
      final cleaned = raw.replaceAll(RegExp(r'```json|```'), '').trim();
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map || decoded['sections'] is! List) return const [];

      final sections = <AiAdviceSectionItem>[];
      for (final item in decoded['sections'] as List) {
        if (item is! Map) continue;
        final text = item['text'];
        if (text is! String || text.trim().isEmpty) continue;
        sections.add(
          AiAdviceSectionItem(
            status: _parseStatus(item['status']),
            text: text.trim(),
            highlights: _parseHighlights(item['highlights']),
          ),
        );
      }
      return sections;
    } catch (e, stack) {
      Catcher2.reportCheckedError(e, stack);
      return const [];
    }
  }

  static List<String> _parseHighlights(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map((highlight) => highlight.trim())
        .where((highlight) => highlight.isNotEmpty)
        .take(_maxHighlightsPerSection)
        .toList();
  }

  static AiAdviceSectionStatus _parseStatus(Object? raw) {
    switch (raw) {
      case 'good':
        return AiAdviceSectionStatus.good;
      case 'bad':
        return AiAdviceSectionStatus.bad;
      default:
        return AiAdviceSectionStatus.normal;
    }
  }
}
