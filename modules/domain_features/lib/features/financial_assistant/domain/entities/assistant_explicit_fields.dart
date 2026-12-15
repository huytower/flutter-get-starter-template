import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import 'assistant_catalog.dart';
import 'assistant_request.dart';

/// Preserves explicit labelled fields without guessing a wallet or category.
class AssistantExplicitFields {
  const AssistantExplicitFields();

  AssistantRequest apply(
    String text,
    AssistantRequest request,
    AssistantCatalog catalog,
  ) {
    if (request.action != 'record') return request;
    String? labelled(String key) {
      final label = RegExp.escape(el.tr(key));
      return RegExp(
        '(?:^|[,;])\\s*$label'
        r'\s*:\s*([^,;]+)',
        caseSensitive: false,
      ).firstMatch(text)?.group(1)?.trim();
    }

    final prefix = RegExp(
      r'^\s*(?:ghi\s+(?:khoản\s+)?)?(chi|thu)(?:\s+(?:tiêu|nhập))?\s*(?:số tiền\s*)?(?:là\s*)?',
      caseSensitive: false,
    ).firstMatch(text);
    final type = prefix == null
        ? request.type
        : prefix.group(1)!.toLowerCase() == 'chi'
        ? 'expense'
        : 'income';
    final amountMatch = prefix == null
        ? null
        : RegExp(
            r'^([1-9]\d{0,2}(?:[.,]\d{3})+|[1-9]\d*)([kK])?(?=$|[\s,;đ₫])',
          ).firstMatch(text.substring(prefix.end));
    final amount = int.tryParse(
      amountMatch?.group(1)?.replaceAll(RegExp(r'[.,]'), '') ?? '',
    );
    final resolvedAmount = amount == null
        ? null
        : amount * (amountMatch?.group(2) == null ? 1 : 1000);
    final walletLabel = labelled(PrjLocaleKeys.assistant_wallet_label);
    final categoryLabel = labelled(PrjLocaleKeys.transaction_category);
    final wallets = catalog.wallets
        .where(
          (item) =>
              catalog.walletLabel(item).toLowerCase() ==
              walletLabel?.toLowerCase(),
        )
        .toList();
    final categories = catalog.categories
        .where(
          (item) =>
              el.tr(item.nameKey).toLowerCase() ==
                  categoryLabel?.toLowerCase() &&
              item.type == type,
        )
        .toList();
    final dateText = labelled(PrjLocaleKeys.assistant_date_label);
    final date = dateText == null ? null : DateTime.tryParse(dateText);
    final hasValidDate =
        date != null && date.toIso8601String().substring(0, 10) == dateText;
    final note = labelled(PrjLocaleKeys.transaction_note);
    return AssistantRequest(
      action: request.action,
      type: type,
      amount: resolvedAmount != null && resolvedAmount <= 1000000000000
          ? resolvedAmount
          : request.amount,
      currency: request.currency,
      walletId: wallets.length == 1 ? wallets.single.id : request.walletId,
      categoryId: categories.length == 1
          ? categories.single.id
          : request.categoryId,
      date: hasValidDate ? date : request.date,
      hasTime: hasValidDate ? false : request.hasTime,
      note: note ?? request.note,
      evidence: request.evidence,
      reply: request.reply,
      hasUnclearEvidence: request.hasUnclearEvidence,
    );
  }

  List<String> missing(AssistantRequest request, AssistantCatalog catalog) => [
    if (!const {'income', 'expense'}.contains(request.type))
      el.tr(PrjLocaleKeys.assistant_expense),
    if (request.amount == null) el.tr(PrjLocaleKeys.assistant_edit_amount),
    if (catalog.wallet(request.walletId) == null)
      el.tr(PrjLocaleKeys.assistant_wallet_label),
    if (catalog.category(request.categoryId, request.type) == null)
      el.tr(PrjLocaleKeys.transaction_category),
  ];
}
