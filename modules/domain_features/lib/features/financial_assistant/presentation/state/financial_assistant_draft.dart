import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_catalog.dart';
import '../../../../core/constant/currency_constants.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../domain/entities/assistant_amount.dart';
import '../../domain/entities/assistant_asset_fields.dart';
import '../../domain/entities/assistant_catalog.dart';
import '../../domain/entities/assistant_operation.dart';
import '../../domain/entities/assistant_write_intent.dart';

/// Recognizes explicit details for the I05 composer. It only describes the
/// visible draft; the Assistant still interprets and validates every submission.
class FinancialAssistantDraft {
  FinancialAssistantDraft(this.text, this.catalog);

  final String text;
  final AssistantCatalog catalog;

  static final _expense = RegExp(
    r'^\s*(?:ghi (?:khoản )?)?(?:chi tiêu|chi)(?: số tiền)?(?=\s|$)'
    r'|^\s*(?:(?:record|log|save|add|create)\s+(?:an?\s+)?)?expense(?:\s+of)?(?=\s|$)'
    r'|^\s*(?:지출|支出|支払い|开支|開支|消费|消費)',
    caseSensitive: false,
  );
  static final _income = RegExp(
    r'^\s*(?:ghi (?:khoản )?)?(?:thu nhập|thu|nhận)(?: số tiền)?(?=\s|$)'
    r'|^\s*(?:(?:record|log|save|add|create)\s+)?income(?:\s+of)?(?=\s|$)'
    r'|^\s*(?:수입|収入|收入)',
    caseSensitive: false,
  );
  static final _isoDate = RegExp(r'(?<!\d)\d{4}-\d\d-\d\d(?!\d)');

  RegExpMatch? get _expensePrefix => _expense.firstMatch(text);
  RegExpMatch? get _incomePrefix => _income.firstMatch(text);

  bool get hasRecordIntent =>
      AssistantOperation.prefix(text) != null ||
      (AssistantWriteIntent.authorizes(text) ||
              _incomePrefix?.group(0)?.trim().toLowerCase() == 'nhận') &&
          (_expensePrefix != null || _incomePrefix != null);

  int? get amount {
    final operation = AssistantOperation.prefix(text);
    if (operation != null)
      return AssistantAmount.parsePrefix(text.substring(operation.end));
    final prefix = _expensePrefix ?? _incomePrefix;
    return prefix == null
        ? null
        : AssistantAmount.parsePrefix(
            text
                .substring(prefix.end)
                .replaceFirst(
                  RegExp(r'^\s*(?:là\s*)?', caseSensitive: false),
                  '',
                ),
          );
  }

  int get filled => hasRecordIntent ? 3 - missingFields.length : 0;

  List<String> get missingFields {
    if (!hasRecordIntent) return [PrjLocaleKeys.assistant_expense];
    final operation = AssistantOperation.prefix(text);
    if (operation != null) {
      final asset = AssistantAssetFields(text, catalog, operation.type);
      return [
        if (this.amount == null) PrjLocaleKeys.transaction_amount,
        if (AssistantOperation.isInvestment(operation.type)
            ? asset.investment == null
            : asset.liability == null)
          AssistantOperation.assetLabelKey(operation.type),
        if (_walletMatch == null) PrjLocaleKeys.assistant_wallet_label,
      ];
    }
    final prefix = _expensePrefix ?? _incomePrefix!;
    final type = _expensePrefix == null
        ? TransactionType.income
        : TransactionType.expense;
    final amount = AssistantAmount.parsePrefix(
      text
          .substring(prefix.end)
          .replaceFirst(RegExp(r'^\s*(?:là\s*)?', caseSensitive: false), ''),
    );
    final hasAmount = amount != null;
    final labels = catalog.categories
        .where((item) => item.type == type)
        .map((item) => el.tr(item.nameKey));
    final category =
        _fieldMatch(PrjLocaleKeys.transaction_category, labels) ??
        _naturalCategory(labels);
    return [
      if (!hasAmount) PrjLocaleKeys.transaction_amount,
      if (category == null) PrjLocaleKeys.transaction_category,
      if (_walletMatch == null) PrjLocaleKeys.assistant_wallet_label,
    ];
  }

  RegExpMatch? _naturalCategory(Iterable<String> labels) {
    final matches = labels
        .where((label) => label.isNotEmpty)
        .map(_matchValue)
        .whereType<RegExpMatch>()
        .toList();
    // Multiple category names in prose require the user to choose explicitly.
    return matches.length == 1 ? matches.single : null;
  }

  RegExpMatch? get _walletMatch => _fieldMatch(
    PrjLocaleKeys.assistant_wallet_label,
    catalog.wallets.map(catalog.walletLabel),
  );

  RegExpMatch? get _dateMatch {
    final explicit = _isoDate.firstMatch(text);
    if (explicit != null) return explicit;
    return _matchValue(el.tr(PrjLocaleKeys.transaction_today)) ??
        _matchValue(el.tr(PrjLocaleKeys.transaction_yesterday));
  }

  RegExpMatch? _matchValue(String value) => RegExp(
    r'(?:^|(?<=[\s,;]))' + RegExp.escape(value) + r'(?=$|[\s,.;])',
    caseSensitive: false,
  ).firstMatch(text);

  RegExpMatch? _fieldMatch(String key, Iterable<String> values) {
    final field = RegExp.escape(el.tr(key));
    final prefix = key == PrjLocaleKeys.assistant_wallet_label
        ? '(?:$field|bằng(?: tài khoản)?|from(?: wallet)?|using)'
        : field;
    final labels = values.where((value) => value.isNotEmpty).toSet().toList()
      ..sort((first, second) => second.length.compareTo(first.length));
    if (labels.isEmpty) return null;
    final options = labels.map(RegExp.escape).join('|');
    return RegExp(
      '(?<![\\p{L}])$prefix\\s*:?\\s+($options)(?![\\p{L}\\p{N}])',
      unicode: true,
      caseSensitive: false,
    ).firstMatch(text);
  }

  String get transactionType =>
      AssistantOperation.prefix(text)?.type ??
      (_expensePrefix == null
          ? TransactionType.income
          : TransactionType.expense);

  String withAsset(String value) {
    final key = el.tr(AssistantOperation.assetLabelKey(transactionType));
    final match = RegExp(
      r'[,;]\s*' + RegExp.escape(key) + r'\s*:[^,;]+',
      caseSensitive: false,
    ).firstMatch(text);
    return match == null
        ? _append('$key: $value')
        : text.replaceRange(match.start, match.end, ', $key: $value');
  }

  String withCategory(String label) => _append(label, separator: ' ');

  String get currencyCode {
    for (final currency in CurrencyCatalog.definitions) {
      if (RegExp(
        r'\b' + currency.code + r'\b',
        caseSensitive: false,
      ).hasMatch(text)) {
        return currency.code;
      }
    }
    return CurrencyConstants.currentPrimaryCurrency;
  }

  String withAmount(String label) {
    final prefix = _expensePrefix ?? _incomePrefix;
    final start = AssistantOperation.prefix(text)?.end ?? prefix?.end;
    if (start == null) return text;
    final fieldEnd = text.indexOf(RegExp('[,;]'), start);
    final boundary = fieldEnd < 0 ? text.length : fieldEnd;
    return '${text.substring(0, boundary).trimRight()} $label${text.substring(boundary)}';
  }

  String withWallet(String label) {
    final match = _walletMatch;
    if (match == null) {
      return _append(
        el.tr(
          AssistantOperation.isOutflow(transactionType)
              ? PrjLocaleKeys.assistant_draft_wallet_out
              : PrjLocaleKeys.assistant_draft_wallet_in,
          namedArgs: {'wallet': label},
        ),
        separator: AssistantOperation.assets.contains(transactionType)
            ? ', '
            : ' ',
      );
    }
    return text.replaceRange(
      match.end - match.group(1)!.length,
      match.end,
      label,
    );
  }

  String withDate(DateTime date) {
    final value = el.DateFormat('yyyy-MM-dd').format(date);
    final match = _dateMatch;
    return match == null
        ? _append('${el.tr(PrjLocaleKeys.assistant_date_label)}: $value')
        : text.replaceRange(match.start, match.end, value);
  }

  String withNotePrompt() {
    final label = el.tr(PrjLocaleKeys.transaction_note);
    return text.toLowerCase().contains('$label:'.toLowerCase())
        ? text
        : _append('$label: ');
  }

  String _append(String field, {String separator = ', '}) =>
      '${text.trimRight().replaceFirst(RegExp(r"[.,;]+$"), "")}$separator$field';
}
