import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import '../../../../core/domain/entities/transaction_entity.dart';
import '../../domain/entities/assistant_catalog.dart';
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
    r'^\s*(?:ghi (?:khoản )?)?(?:thu nhập|thu)(?: số tiền)?(?=\s|$)'
    r'|^\s*(?:(?:record|log|save|add|create)\s+)?income(?:\s+of)?(?=\s|$)'
    r'|^\s*(?:수입|収入|收入)',
    caseSensitive: false,
  );
  static final _amount = RegExp(
    r'^\s*(?:(?:VND|USD|EUR|JPY|KRW|CNY|[$€¥₩])\s*)?([1-9]\d{0,2}(?:[.,]\d{3})+|[1-9]\d*)([kK])?(?=$|[\s,.;đ₫$€¥₩])(?![.,]\d)',
  );
  static final _isoDate = RegExp(r'(?<!\d)\d{4}-\d\d-\d\d(?!\d)');

  RegExpMatch? get _expensePrefix => _expense.firstMatch(text);
  RegExpMatch? get _incomePrefix => _income.firstMatch(text);

  bool get hasRecordIntent =>
      AssistantWriteIntent.authorizes(text) &&
      (_expensePrefix != null || _incomePrefix != null);

  int get filled => hasRecordIntent ? 3 - missingFields.length : 0;

  List<String> get missingFields {
    if (!hasRecordIntent) return [PrjLocaleKeys.assistant_expense];
    final prefix = _expensePrefix ?? _incomePrefix!;
    final type = _expensePrefix == null
        ? TransactionType.income
        : TransactionType.expense;
    final amountMatch = _amount.firstMatch(
      text
          .substring(prefix.end)
          .replaceFirst(RegExp(r'^\s*(?:là\s*)?', caseSensitive: false), ''),
    );
    final amount = int.tryParse(
      amountMatch?.group(1)?.replaceAll(RegExp(r'[.,]'), '') ?? '',
    );
    final multiplier = amountMatch?.group(2) == null ? 1 : 1000;
    final hasAmount = amount != null && amount <= 1000000000000 ~/ multiplier;
    final category = _fieldMatch(
      PrjLocaleKeys.transaction_category,
      catalog.categories
          .where((item) => item.type == type)
          .map((item) => el.tr(item.nameKey)),
    );
    return [
      if (!hasAmount) PrjLocaleKeys.transaction_amount,
      if (category == null) PrjLocaleKeys.transaction_category,
      if (_walletMatch == null) PrjLocaleKeys.assistant_wallet_label,
    ];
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
      _expensePrefix == null ? TransactionType.income : TransactionType.expense;

  String withCategory(String label) =>
      _append('${el.tr(PrjLocaleKeys.transaction_category)}: $label');

  String withCurrency(String code) {
    final original = text.trimRight().replaceFirst(
      RegExp(r'\s+(?:VND|USD|EUR|JPY|KRW|CNY)$'),
      '',
    );
    return '$original $code ';
  }

  String withWallet(String label) {
    final match = _walletMatch;
    if (match == null) {
      return _append('${el.tr(PrjLocaleKeys.assistant_wallet_label)}: $label');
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

  String _append(String field) =>
      '${text.trimRight().replaceFirst(RegExp(r"[.,;]+$"), "")}, $field';
}
