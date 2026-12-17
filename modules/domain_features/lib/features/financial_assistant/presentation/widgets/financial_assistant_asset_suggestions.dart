import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/money_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/presentation/helper/quick_amount_values.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../domain/entities/assistant_catalog.dart';
import '../../domain/entities/assistant_operation.dart';
import '../state/financial_assistant_draft.dart';

/// Uses the same asset directions and quick amounts as the manual forms.
class FinancialAssistantAssetSuggestions {
  const FinancialAssistantAssetSuggestions(
    this.catalog,
    this.birthYear,
    this.color,
  );
  final AssistantCatalog catalog;
  final int? birthYear;
  final Color? color;

  CcAssistantDraft describe(
    FinancialAssistantDraft draft, {
    required Future<String?> Function(BuildContext) pickWallet,
    required Future<String?> Function(BuildContext) pickDate,
  }) {
    final type = draft.transactionType;
    final missing = draft.missingFields;
    final assetKey = AssistantOperation.assetLabelKey(type);
    final amountStep = missing.contains(PrjLocaleKeys.transaction_amount);
    final assetStep = !amountStep && missing.contains(assetKey);
    final walletStep =
        !amountStep &&
        !assetStep &&
        missing.contains(PrjLocaleKeys.assistant_wallet_label);
    final amounts = AssistantOperation.isInvestment(type)
        ? MoneyConstants.getInvestmentSuggestions(
            birthYear,
            currencyCode: draft.currencyCode,
          )
        : MoneyConstants.getLiabilitySuggestions(
            birthYear,
            currencyCode: draft.currencyCode,
          );
    return CcAssistantDraft(
      suggestionColor: color,
      progress: (
        filled: 3 - missing.length,
        total: 3,
        label: missing.isEmpty
            ? el.tr(PrjLocaleKeys.assistant_draft_ready)
            : amountStep
            ? el.tr(PrjLocaleKeys.assistant_ask_amount)
            : assetStep
            ? '${el.tr(assetKey)}?'
            : el.tr(PrjLocaleKeys.assistant_ask_wallet),
      ),
      statusLabel: amountStep ? draft.currencyCode : null,
      quickValues: amountStep
          ? [
              for (final value in QuickAmountValues.from(
                amounts,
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
      choices: [
        if (assetStep && AssistantOperation.isInvestment(type))
          for (final asset in catalog.investments)
            (
              id: asset.id,
              label: catalog.walletLabel(asset),
              detail: asset.currencyCode,
              hasEnabled: true,
              selection: (
                label: catalog.walletLabel(asset),
                icon: null,
                apply: (_) async => draft.withAsset(catalog.walletLabel(asset)),
              ),
            ),
        if (assetStep && AssistantOperation.isDebt(type))
          for (final debt in catalog.liabilities.where(
            (item) =>
                item.liability.hasBorrow == AssistantOperation.isBorrow(type),
          ))
            (
              id: debt.liability.id,
              label: debt.liability.categoryLabel,
              detail: MoneyFormatter.formatWithSymbol(
                debt.remainingToShow,
                currencyCode: debt.liability.currencyCode,
              ),
              hasEnabled:
                  !AssistantOperation.isSettlement(type) || !debt.hasSettled,
              selection: (
                label: debt.liability.categoryLabel,
                icon: null,
                apply: (_) async =>
                    draft.withAsset(debt.liability.categoryLabel),
              ),
            ),
        if (walletStep)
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
              hasEnabled:
                  !AssistantOperation.isOutflow(type) ||
                  draft.amount == null ||
                  catalog.balanceCurrency != draft.currencyCode ||
                  catalog.spendable[wallet.id] == null ||
                  draft.amount! <= catalog.spendable[wallet.id]!,
              selection: (
                label: catalog.walletLabel(wallet),
                icon: null,
                apply: (_) async =>
                    draft.withWallet(catalog.walletLabel(wallet)),
              ),
            ),
      ],
      suggestions: missing.isEmpty
          ? [
              (
                label: el.tr(PrjLocaleKeys.assistant_edit_wallet),
                icon: Icons.account_balance_wallet_outlined,
                apply: pickWallet,
              ),
              (
                label: el.tr(PrjLocaleKeys.assistant_edit_date),
                icon: Icons.calendar_today_outlined,
                apply: pickDate,
              ),
              (
                label: el.tr(PrjLocaleKeys.assistant_edit_note),
                icon: Icons.notes_rounded,
                apply: (_) async => draft.withNotePrompt(),
              ),
            ]
          : const [],
    );
  }
}
