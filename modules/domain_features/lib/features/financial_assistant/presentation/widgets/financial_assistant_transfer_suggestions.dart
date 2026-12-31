import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantDraft, CcAssistantDraftSuggestion;
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/domain/entities/transaction_entity.dart';
import '../../domain/entities/assistant_catalog.dart';
import '../../domain/entities/assistant_request.dart';
import '../../domain/entities/assistant_transfer_fields.dart';

class FinancialAssistantTransferSuggestions {
  const FinancialAssistantTransferSuggestions(this.catalog);
  final AssistantCatalog catalog;

  static CcAssistantDraftSuggestion open(
    Future<void> Function(BuildContext) onOpen,
  ) => (
    label: el.tr(PrjLocaleKeys.transaction_transfer_money),
    icon: Icons.swap_horiz_rounded,
    apply: (context) async {
      await onOpen(context);
      return null;
    },
  );

  CcAssistantDraft describe(String text) {
    final request = AssistantTransferFields(text, catalog).apply(
      const AssistantRequest(
        action: 'record',
        type: TransactionType.transferOut,
      ),
    );
    final source = catalog.wallet(request.walletId);
    final destination = catalog.wallet(request.destinationWalletId);
    final missing = [
      if (request.amount == null) PrjLocaleKeys.transaction_amount,
      if (source == null) PrjLocaleKeys.transaction_transfer_from,
      if (destination == null || destination.id == source?.id)
        PrjLocaleKeys.transaction_transfer_to,
    ];
    final key = missing.firstOrNull;
    return CcAssistantDraft(
      progress: (
        filled: 3 - missing.length,
        total: 3,
        label: el.tr(key ?? PrjLocaleKeys.assistant_draft_ready),
      ),
      suggestions: [
        if (key == PrjLocaleKeys.transaction_transfer_from ||
            key == PrjLocaleKeys.transaction_transfer_to)
          for (final wallet in catalog.wallets)
            if (key != PrjLocaleKeys.transaction_transfer_to ||
                wallet.id != source?.id)
              (
                label: catalog.walletLabel(wallet),
                icon: null,
                apply: (_) async =>
                    '${text.trimRight()}, ${el.tr(key!)}: ${catalog.walletLabel(wallet)}',
              ),
      ],
    );
  }
}
