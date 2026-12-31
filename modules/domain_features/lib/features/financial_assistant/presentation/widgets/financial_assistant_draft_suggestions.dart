import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantDraft, CcAssistantDraftSuggestion;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/constant/money_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/domain/entities/wallet_entity.dart';
import '../../../../core/presentation/helper/quick_amount_values.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../report/domain/report_range.dart';
import '../../../wallet/presentation/helper/wallet_pop_icons.dart';
import '../../domain/entities/assistant_catalog.dart';
import '../../domain/entities/assistant_operation.dart';
import '../../domain/entities/assistant_transfer_fields.dart';
import '../state/financial_assistant_draft.dart';
import 'financial_assistant_asset_suggestions.dart';
import 'financial_assistant_lookup_suggestions.dart';
import 'financial_assistant_transfer_suggestions.dart';

class FinancialAssistantDraftSuggestions {
  const FinancialAssistantDraftSuggestions(
    this.catalog,
    this.templates, {
    this.birthYear,
    this.operationColor,
    this.onTransfer,
  });

  final Color Function(String)? operationColor;
  final Future<void> Function(BuildContext)? onTransfer;
  final AssistantCatalog catalog;
  final int? birthYear;
  final List<({String label, String prompt})> templates;

  CcAssistantDraft describe(String text) {
    if (AssistantTransferFields(text, catalog).hasIntent) {
      return FinancialAssistantTransferSuggestions(catalog).describe(text);
    }
    final lookup = FinancialAssistantLookupSuggestions(catalog);
    if (text.trim().isNotEmpty && lookup.accepts(text))
      return lookup.describe(text);
    final draft = FinancialAssistantDraft(text, catalog);
    const total = 3;
    if (AssistantOperation.assets.contains(draft.transactionType)) {
      return FinancialAssistantAssetSuggestions(
        catalog,
        birthYear,
        operationColor?.call(draft.transactionType),
      ).describe(
        draft,
        pickWallet: (context) => _pickWallet(context, draft),
        pickDate: (context) => _pickDate(context, draft),
      );
    }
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
          for (final template in templates) ...[
            (
              label: template.label,
              icon: _hasLockedTemplate(template.label)
                  ? Icons.lock_rounded
                  : null,
              apply: (_) async => _hasLockedTemplate(template.label)
                  ? null
                  : '${template.prompt}${text.trimLeft()}',
            ),
            if (onTransfer != null &&
                template.label == el.tr(PrjLocaleKeys.assistant_lookup))
              FinancialAssistantTransferSuggestions.open(onTransfer!),
          ],
          if (onTransfer != null &&
              !templates.any(
                (template) =>
                    template.label == el.tr(PrjLocaleKeys.assistant_lookup),
              ))
            FinancialAssistantTransferSuggestions.open(onTransfer!),
        ],
      );
    }
    final filled = draft.filled;
    final hasWalletStep =
        draft.missingFields.isNotEmpty &&
        draft.missingFields.first == PrjLocaleKeys.assistant_wallet_label;
    final eligible = catalog.wallets
        .where((wallet) => !_hasInsufficient(wallet, draft))
        .toList();
    final hasAutoWallet =
        hasWalletStep &&
        draft.transactionType == 'expense' &&
        catalog.wallets.length == 2 &&
        eligible.length == 1 &&
        catalog.balanceCurrency == draft.currencyCode &&
        catalog.wallets.every(
          (wallet) => catalog.spendable.containsKey(wallet.id),
        );
    return CcAssistantDraft(
      suggestionColor: draft.transactionType == 'expense'
          ? PrjColors.expenseAccent
          : PrjColors.incomeAccent,
      progress: (
        filled: filled,
        total: total,
        label: filled == total
            ? el.tr(PrjLocaleKeys.assistant_draft_ready)
            : el.tr(_questionKey(draft.missingFields.first)),
      ),
      replacementText: hasAutoWallet
          ? draft.withWallet(catalog.walletLabel(eligible.single))
          : null,
      choices: hasWalletStep
          ? [
              for (final wallet in catalog.wallets)
                (
                  id: wallet.id,
                  label: catalog.walletLabel(wallet),
                  detail: catalog.balances[wallet.id] == null
                      ? '—'
                      : MoneyFormatter.formatWithSymbol(
                          catalog.balances[wallet.id]!,
                          currencyCode: wallet.currencyCode,
                        ),
                  hasEnabled: !_hasInsufficient(wallet, draft),
                  selection: (
                    label: catalog.walletLabel(wallet),
                    icon: null,
                    apply: (_) async =>
                        draft.withWallet(catalog.walletLabel(wallet)),
                  ),
                ),
            ]
          : const [],
      quickValues:
          draft.missingFields.contains(PrjLocaleKeys.transaction_amount)
          ? [
              for (final value in QuickAmountValues.from(
                MoneyConstants.getExpenseSuggestions(
                  birthYear,
                  currencyCode: draft.currencyCode,
                ),
                currencyCode: draft.currencyCode,
              ))
                CcQuickValue(
                  label: TransactionFormHelpers.formatShort(
                    value.value,
                    currencyCode: draft.currencyCode,
                  ),
                  value: (
                    label: TransactionFormHelpers.formatShort(
                      value.value,
                      currencyCode: draft.currencyCode,
                    ),
                    icon: null,
                    apply: (_) async => draft.withAmount(
                      TransactionFormHelpers.formatShort(
                        value.value,
                        currencyCode: draft.currencyCode,
                      ),
                    ),
                  ),
                ),
            ]
          : const [],
      statusLabel:
          draft.missingFields.contains(PrjLocaleKeys.transaction_amount)
          ? draft.currencyCode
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

  bool _hasLockedTemplate(String label) => AssistantOperation.assets.any(
    (type) =>
        AssistantOperation.label(type) == label &&
        !catalog.allowedAssetTypes.contains(type),
  );

  bool _hasInsufficient(WalletEntity wallet, FinancialAssistantDraft draft) {
    final available = catalog.spendable[wallet.id];
    return AssistantOperation.isOutflow(draft.transactionType) &&
        draft.amount != null &&
        catalog.balanceCurrency == draft.currencyCode &&
        available != null &&
        draft.amount! > available;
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
        body: CcSymmetricPadding(
          horizontal: CcPaddingParams.PAGE_MD,
          vertical: CcPaddingParams.SPACE_SM,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final wallet in catalog.wallets)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: context.respPadding(CcPaddingParams.SPACE_SM),
                  ),
                  child: Semantics(
                    enabled: !_hasInsufficient(wallet, draft),
                    child: Opacity(
                      opacity: _hasInsufficient(wallet, draft) ? 0.45 : 1,
                      child: CcOptionTile(
                        leading: PrjStyleIcon(
                          popIcon: WalletPopIcons.of(wallet.type),
                          popSize: context.respIconSize(baseSize: 24),
                          child: CcIconToken(
                            iconDataFromCode(wallet.iconCode),
                            size: context.respIconSize(baseSize: 24),
                          ),
                        ),
                        title: catalog.walletLabel(wallet),
                        trailingText: catalog.balances[wallet.id] == null
                            ? '—'
                            : MoneyFormatter.formatWithSymbol(
                                catalog.balances[wallet.id]!,
                                currencyCode: wallet.currencyCode,
                              ),
                        trailingColor: (catalog.balances[wallet.id] ?? 0) < 0
                            ? context.ccStatusColors.error
                            : context.ccStatusColors.success,
                        onTap: _hasInsufficient(wallet, draft)
                            ? null
                            : () => Navigator.of(
                                context,
                              ).pop(catalog.walletLabel(wallet)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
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
