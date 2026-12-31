import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import '../../../../core/domain/entities/transaction_entity.dart';
import 'assistant_amount.dart';
import 'assistant_asset_fields.dart';
import 'assistant_catalog.dart';
import 'assistant_operation.dart';
import 'assistant_request.dart';
import 'assistant_transfer_fields.dart';
import 'assistant_write_intent.dart';

/// Preserves explicit labelled fields without guessing a wallet or category.
class AssistantExplicitFields {
  const AssistantExplicitFields();

  AssistantRequest apply(
    String text,
    AssistantRequest request,
    AssistantCatalog catalog,
  ) {
    if (request.action == 'lookup' || AssistantWriteIntent.isReadOnly(text)) {
      return _lookup(text, request, catalog);
    }
    if (request.action != 'record') return request;
    final transfer = AssistantTransferFields(text, catalog);
    if (transfer.hasIntent || request.type == TransactionType.transferOut) {
      return transfer.apply(request);
    }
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
    final operation = AssistantOperation.prefix(text);
    final type =
        operation?.type ??
        (prefix == null
            ? request.type
            : prefix.group(1)!.toLowerCase() == 'chi'
            ? 'expense'
            : 'income');
    final resolvedAmount = operation != null
        ? AssistantAmount.parsePrefix(text.substring(operation.end))
        : prefix == null
        ? null
        : AssistantAmount.parsePrefix(text.substring(prefix.end));
    final walletLabel =
        labelled(PrjLocaleKeys.assistant_wallet_label) ??
        _naturalWallet(text, catalog, type);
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
    final assets = AssistantAssetFields(text, catalog, type ?? '');
    return AssistantRequest(
      action: request.action,
      type: type,
      amount: resolvedAmount != null && resolvedAmount <= 1000000000000
          ? resolvedAmount
          : request.amount,
      currency: request.currency,
      walletId: wallets.length == 1 ? wallets.single.id : request.walletId,
      investmentWalletId:
          (assets.hasAmbiguousInvestment || assets.hasUnresolvedExplicitAsset)
          ? null
          : assets.investment?.id ?? request.investmentWalletId,
      liabilityId:
          (assets.hasAmbiguousLiability ||
              assets.hasUnresolvedExplicitAsset ||
              assets.hasConflictingLiability)
          ? null
          : assets.liability?.liability.id ?? request.liabilityId,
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

  AssistantRequest _lookup(
    String text,
    AssistantRequest request,
    AssistantCatalog catalog,
  ) {
    final allDates = text.contains(el.tr(PrjLocaleKeys.assistant_whole_book));
    final allCategories = text.contains(
      el.tr(PrjLocaleKeys.lookup_all_categories),
    );
    final category = catalog.categories
        .where(
          (item) =>
              text.contains(
                '${el.tr(PrjLocaleKeys.transaction_category)}: ${el.tr(item.nameKey)}',
              ) &&
              (request.type == null || item.type == request.type),
        )
        .firstOrNull;
    return AssistantRequest(
      action: 'lookup',
      type: request.type,
      amount: request.amount,
      currency: request.currency,
      walletId: request.walletId,
      destinationWalletId: request.destinationWalletId,
      investmentWalletId: request.investmentWalletId,
      liabilityId: request.liabilityId,
      categoryId: allCategories ? null : category?.id ?? request.categoryId,
      date: allDates ? null : request.date,
      hasTime: false,
      evidence: request.evidence,
      reply: request.reply,
      hasUnclearEvidence: request.hasUnclearEvidence,
    );
  }

  String? _naturalWallet(String text, AssistantCatalog catalog, String? type) {
    final key = AssistantOperation.isOutflow(type ?? '')
        ? PrjLocaleKeys.assistant_draft_wallet_out
        : PrjLocaleKeys.assistant_draft_wallet_in;
    final matches = catalog.wallets.where((wallet) {
      final phrase = el.tr(
        key,
        namedArgs: {'wallet': catalog.walletLabel(wallet)},
      );
      return RegExp(
        RegExp.escape(phrase) + r'(?=$|[\s,.;])',
        caseSensitive: false,
      ).hasMatch(text);
    }).toList();
    return matches.length == 1 ? catalog.walletLabel(matches.single) : null;
  }

  List<String> missing(AssistantRequest request, AssistantCatalog catalog) => [
    if (!AssistantOperation.types.contains(request.type))
      el.tr(PrjLocaleKeys.assistant_expense),
    if (request.amount == null) el.tr(PrjLocaleKeys.assistant_edit_amount),
    if (catalog.wallet(request.walletId) == null)
      el.tr(
        request.type == TransactionType.transferOut
            ? PrjLocaleKeys.transaction_transfer_from
            : PrjLocaleKeys.assistant_wallet_label,
      ),
    if (request.type == TransactionType.transferOut &&
        catalog.wallet(request.destinationWalletId) == null)
      el.tr(PrjLocaleKeys.transaction_transfer_to),
    if (AssistantOperation.isInvestment(request.type) &&
        catalog.investment(request.investmentWalletId) == null)
      el.tr(AssistantOperation.assetLabelKey(request.type)),
    if (AssistantOperation.isDebt(request.type) &&
        catalog.liability(request.liabilityId, request.type) == null)
      el.tr(AssistantOperation.assetLabelKey(request.type)),
    if (!AssistantOperation.assets.contains(request.type) &&
        request.type != TransactionType.transferOut &&
        catalog.category(request.categoryId, request.type) == null)
      el.tr(PrjLocaleKeys.transaction_category),
  ];
}
