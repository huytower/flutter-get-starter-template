import 'package:easy_localization/easy_localization.dart' as el;
import 'package:message/export_message.dart';

import '../../../../core/domain/entities/transaction_entity.dart';

/// Transaction directions shared by chat interpretation, tags and validation.
abstract final class AssistantOperation {
  static const assets = [
    TransactionType.investmentOut,
    TransactionType.investmentReturn,
    TransactionType.debtBorrow,
    TransactionType.debtRepay,
    TransactionType.debtLend,
    TransactionType.debtCollect,
  ];
  static const types = [
    TransactionType.expense,
    TransactionType.income,
    TransactionType.transferOut,
    ...assets,
  ];

  static bool isInvestment(String? type) =>
      type == TransactionType.investmentOut ||
      type == TransactionType.investmentReturn;
  static bool isDebt(String? type) =>
      assets.contains(type) && !isInvestment(type);
  static bool isBorrow(String? type) =>
      type == TransactionType.debtBorrow || type == TransactionType.debtRepay;
  static bool isSettlement(String? type) =>
      type == TransactionType.debtRepay || type == TransactionType.debtCollect;
  static bool isOutflow(String? type) => const [
    TransactionType.expense,
    TransactionType.transferOut,
    TransactionType.investmentOut,
    TransactionType.debtRepay,
    TransactionType.debtLend,
  ].contains(type);

  static String labelKey(String type) => switch (type) {
    TransactionType.transferOut => PrjLocaleKeys.transaction_transfer_money,
    TransactionType.investmentOut =>
      PrjLocaleKeys.transaction_investment_contribution,
    TransactionType.investmentReturn =>
      PrjLocaleKeys.transaction_investment_return,
    TransactionType.debtBorrow =>
      PrjLocaleKeys.transaction_liability_direction_borrow,
    TransactionType.debtRepay => PrjLocaleKeys.transaction_record_repay,
    TransactionType.debtLend =>
      PrjLocaleKeys.transaction_liability_direction_lend,
    TransactionType.debtCollect => PrjLocaleKeys.transaction_record_collect,
    TransactionType.income => PrjLocaleKeys.assistant_income,
    _ => PrjLocaleKeys.assistant_expense,
  };

  static String label(String type) => isInvestment(type)
      ? '${el.tr(PrjLocaleKeys.transaction_investment)} · ${el.tr(labelKey(type))}'
      : el.tr(labelKey(type));

  static String assetLabelKey(String? type) => isInvestment(type)
      ? PrjLocaleKeys.transaction_investment_item
      : PrjLocaleKeys.transaction_liability_name_label;

  /// Recognizes translated form labels and common Vietnamese bookkeeping terms.
  static ({String type, int end})? prefix(String text) {
    ({String type, int end})? best;
    for (final type in assets) {
      final aliases = [
        label(type),
        el.tr(labelKey(type)),
        ...switch (type) {
          TransactionType.investmentOut => [
            'Góp vốn đầu tư',
            'Góp vốn',
            'Đầu tư',
            'Contribute',
            'Invest',
          ],
          TransactionType.investmentReturn => [
            'Thu lãi',
            'Nhận lãi đầu tư',
            'Nhận lợi nhuận',
            'Thu lợi nhuận',
            'Investment return',
          ],
          TransactionType.debtBorrow => ['Đi vay', 'Vay thêm', 'Vay', 'Borrow'],
          TransactionType.debtRepay => ['Trả nợ', 'Trả khoản vay', 'Repay'],
          TransactionType.debtLend => ['Cho vay', 'Cho mượn', 'Lend'],
          _ => ['Thu nợ', 'Thu hồi nợ', 'Collect debt'],
        },
      ];
      aliases.sort((a, b) => b.length.compareTo(a.length));
      for (final alias in aliases) {
        final match = RegExp(
          r'^\s*(?:ghi\s+)?' + RegExp.escape(alias) + r'(?=\s|$)',
          caseSensitive: false,
        ).firstMatch(text);
        if (match != null && (best == null || match.end > best.end))
          best = (type: type, end: match.end);
      }
    }
    return best;
  }
}
