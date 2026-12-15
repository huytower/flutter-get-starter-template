import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantDraft, CcAssistantDraftSuggestion;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../report/domain/report_range.dart';
import '../../domain/entities/assistant_catalog.dart';
import '../state/financial_assistant_draft.dart';
import 'financial_assistant_currency_picker.dart';

class FinancialAssistantDraftSuggestions {
  const FinancialAssistantDraftSuggestions(this.catalog, this.templates);

  final AssistantCatalog catalog;
  final List<({String label, String prompt})> templates;

  CcAssistantDraft describe(String text) {
    final draft = FinancialAssistantDraft(text, catalog);
    const total = 3;
    if (!draft.hasRecordIntent) {
      return CcAssistantDraft(
        progress: text.trim().isEmpty
            ? (
                filled: 0,
                total: total,
                label: '${el.tr(PrjLocaleKeys.assistant_expense)}?',
              )
            : null,
        suggestions: [
          for (final template in templates)
            (
              label: template.label,
              icon: null,
              apply: (_) async => '${template.prompt}${text.trimLeft()}',
            ),
        ],
      );
    }
    final filled = draft.filled;
    return CcAssistantDraft(
      progress: (
        filled: filled,
        total: total,
        label: filled == total
            ? el.tr(PrjLocaleKeys.assistant_draft_ready)
            : el.tr(_questionKey(draft.missingFields.first)),
      ),
      statusAction:
          draft.missingFields.contains(PrjLocaleKeys.transaction_amount)
          ? (
              label: el.tr(PrjLocaleKeys.profile_currency),
              icon: Icons.attach_money_rounded,
              apply: (context) async {
                final code = await FinancialAssistantCurrencyPicker.show(
                  context,
                );
                return code == null ? null : draft.withCurrency(code);
              },
            )
          : null,
      suggestions: <CcAssistantDraftSuggestion>[
        if (draft.missingFields.isNotEmpty &&
            draft.missingFields.first == PrjLocaleKeys.transaction_category)
          for (final category in catalog.categories.where(
            (item) => item.type == draft.transactionType,
          ))
            (
              label: el.tr(category.nameKey),
              icon: null,
              apply: (_) async => draft.withCategory(el.tr(category.nameKey)),
            ),
        if (draft.missingFields.isNotEmpty &&
            draft.missingFields.first == PrjLocaleKeys.assistant_wallet_label)
          for (final wallet in catalog.wallets)
            (
              label: catalog.walletLabel(wallet),
              icon: null,
              apply: (_) async => draft.withWallet(catalog.walletLabel(wallet)),
            ),
        if (filled == total) ...[
          if (catalog.wallets.isNotEmpty)
            (
              label: el.tr(PrjLocaleKeys.assistant_edit_wallet),
              icon: Icons.account_balance_wallet_outlined,
              apply: (context) => _pickWallet(context, draft),
            ),
          (
            label: el.tr(PrjLocaleKeys.assistant_edit_date),
            icon: Icons.calendar_today_outlined,
            apply: (context) => _pickDate(context, draft),
          ),
          (
            label: el.tr(PrjLocaleKeys.assistant_edit_note),
            icon: Icons.notes_rounded,
            apply: (_) async => draft.withNotePrompt(),
          ),
        ],
      ],
    );
  }

  String _questionKey(String key) => switch (key) {
    PrjLocaleKeys.transaction_amount => PrjLocaleKeys.assistant_ask_amount,
    PrjLocaleKeys.transaction_category => PrjLocaleKeys.assistant_ask_category,
    _ => PrjLocaleKeys.assistant_ask_wallet,
  };

  Future<String?> _pickWallet(
    BuildContext context,
    FinancialAssistantDraft draft,
  ) async {
    final wallets = await CcAdaptiveBottomSheet.show<String>(
      context: context,
      builder: (context) => CcPickerSheetFrame(
        title: el.tr(PrjLocaleKeys.assistant_wallet_label),
        icon: Icons.account_balance_wallet_outlined,
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final wallet in catalog.wallets)
              ListTile(
                title: Text(
                  catalog.walletLabel(wallet),
                  style: context.ccTextTheme.bodyMedium,
                ),
                onTap: () =>
                    Navigator.of(context).pop(catalog.walletLabel(wallet)),
              ),
          ],
        ),
      ),
    );
    return wallets == null ? null : draft.withWallet(wallets);
  }

  Future<String?> _pickDate(
    BuildContext context,
    FinancialAssistantDraft draft,
  ) async {
    final now = DateTime.now();
    final date = await CcDatePickerSheet.show(
      context,
      initialDate: now,
      firstDate: ReportRange.yearly.bounds(now).start,
      lastDate: now,
    );
    return date == null ? null : draft.withDate(date);
  }
}
