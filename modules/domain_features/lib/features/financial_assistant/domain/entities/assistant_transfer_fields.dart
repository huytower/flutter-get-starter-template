import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import '../../../../core/domain/entities/transaction_entity.dart';
import 'assistant_amount.dart';
import 'assistant_catalog.dart';
import 'assistant_request.dart';
import 'assistant_write_intent.dart';

class AssistantTransferFields {
  const AssistantTransferFields(this.text, this.catalog);
  final String text;
  final AssistantCatalog catalog;

  static final _prefix = RegExp(
    r'^\s*(?:ghi\s+)?(?:chuyển(?: tiền)?|điều chuyển|transfer)(?=\s|$)',
    caseSensitive: false,
  );

  bool get hasIntent =>
      _prefix.hasMatch(text) && !AssistantWriteIntent.isReadOnly(text);

  AssistantRequest apply(AssistantRequest request) {
    String? field(String key) => RegExp(
      r'(?:^|[,;])\s*' + RegExp.escape(el.tr(key)) + r'\s*:\s*([^,;]+)',
      caseSensitive: false,
    ).firstMatch(text)?.group(1)?.trim();
    final natural = RegExp(
      r'(?:từ(?: ví)?|from(?: wallet)?)\s+(.+?)\s+'
      r'(?:sang(?: ví)?|đến(?: ví)?|to(?: wallet)?)\s+(.+?)(?=$|[,;])',
      caseSensitive: false,
    ).firstMatch(text);
    final source =
        field(PrjLocaleKeys.transaction_transfer_from) ?? natural?.group(1);
    final destination =
        field(PrjLocaleKeys.transaction_transfer_to) ?? natural?.group(2);
    String? walletId(String? label, String? fallback) {
      if (label == null) return fallback;
      final matches = catalog.wallets.where(
        (wallet) =>
            catalog.walletLabel(wallet).toLowerCase() ==
            label.trim().toLowerCase(),
      );
      return matches.length == 1 ? matches.single.id : null;
    }

    final prefix = _prefix.firstMatch(text);
    final amount = prefix == null
        ? null
        : AssistantAmount.parsePrefix(text.substring(prefix.end));
    final hasNumericAmount =
        prefix != null &&
        RegExp(
          r'^\s*(?:(?:VND|USD|EUR|JPY|KRW|CNY|[$€¥₩])\s*)?[+-]?\d',
          caseSensitive: false,
        ).hasMatch(text.substring(prefix.end));
    return AssistantRequest(
      action: request.action,
      type: TransactionType.transferOut,
      amount: amount ?? (hasNumericAmount ? null : request.amount),
      currency: request.currency,
      walletId: walletId(source, request.walletId),
      destinationWalletId: walletId(destination, request.destinationWalletId),
      date: request.date,
      hasTime: request.hasTime,
      note: request.note,
      evidence: request.evidence,
      reply: request.reply,
      hasUnclearEvidence: request.hasUnclearEvidence,
    );
  }
}
