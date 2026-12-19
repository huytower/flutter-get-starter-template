import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../domain/entities/assistant_catalog.dart';
import '../../domain/entities/assistant_write_intent.dart';

class FinancialAssistantLookupSuggestions {
  const FinancialAssistantLookupSuggestions(this.catalog);
  final AssistantCatalog catalog;

  bool accepts(String text) =>
      AssistantWriteIntent.isReadOnly(text) ||
      text.startsWith(el.tr(PrjLocaleKeys.assistant_lookup_template).trim());

  CcAssistantDraft describe(String text) {
    final day =
        RegExp(r'\d{4}-\d\d-\d\d').hasMatch(text) ||
        text.toLowerCase().contains(
          el.tr(PrjLocaleKeys.transaction_today).toLowerCase(),
        ) ||
        text.toLowerCase().contains(
          el.tr(PrjLocaleKeys.transaction_yesterday).toLowerCase(),
        ) ||
        text.contains(el.tr(PrjLocaleKeys.assistant_whole_book));
    final types = [
      ('expense', el.tr(PrjLocaleKeys.assistant_expense)),
      ('income', el.tr(PrjLocaleKeys.assistant_income)),
    ];
    final type = types
        .where(
          (item) =>
              text.contains(item.$2) ||
              RegExp(
                item.$1 == 'expense'
                    ? r'\b(?:chi|expense)\b'
                    : r'\b(?:thu|income)\b',
                caseSensitive: false,
              ).hasMatch(text),
        )
        .firstOrNull;
    final categories = catalog.categories.where(
      (item) => item.type == type?.$1,
    );
    final hasCategory = text.contains(
      '${el.tr(PrjLocaleKeys.transaction_category)}:',
    );
    final filled =
        (day ? 1 : 0) + (type != null ? 1 : 0) + (hasCategory ? 1 : 0);
    String append(String value) => '${text.trimRight()}, $value';
    return CcAssistantDraft(
      progress: (
        filled: filled,
        total: 3,
        label: !day
            ? el.tr(PrjLocaleKeys.lookup_ask_date)
            : type == null
            ? el.tr(PrjLocaleKeys.lookup_ask_type)
            : !hasCategory
            ? el.tr(PrjLocaleKeys.assistant_ask_category)
            : el.tr(PrjLocaleKeys.assistant_draft_ready),
      ),
      suggestions: [
        if (!day) ...[
          for (final label in [
            el.tr(PrjLocaleKeys.transaction_today),
            el.tr(PrjLocaleKeys.transaction_yesterday),
            el.tr(PrjLocaleKeys.assistant_whole_book),
          ])
            (label: label, icon: null, apply: (_) async => append(label)),
          (
            label: el.tr(PrjLocaleKeys.assistant_edit_date),
            icon: Icons.calendar_today_outlined,
            apply: (context) async {
              final now = DateTime.now();
              final date = await CcDatePickerSheet.show(
                context,
                initialDate: now,
                firstDate: DateTime(now.year - 10),
                lastDate: now,
              );
              return date == null
                  ? null
                  : append(el.DateFormat('yyyy-MM-dd').format(date));
            },
          ),
        ] else if (type == null)
          for (final item in types)
            (label: item.$2, icon: null, apply: (_) async => append(item.$2))
        else if (!hasCategory) ...[
          (
            label: el.tr(PrjLocaleKeys.lookup_all_categories),
            icon: null,
            apply: (_) async => append(
              '${el.tr(PrjLocaleKeys.transaction_category)}: ${el.tr(PrjLocaleKeys.lookup_all_categories)}',
            ),
          ),
          for (final item in categories.take(4))
            (
              label: el.tr(item.nameKey),
              icon: null,
              apply: (_) async => append(
                '${el.tr(PrjLocaleKeys.transaction_category)}: ${el.tr(item.nameKey)}',
              ),
            ),
        ],
      ],
    );
  }
}
