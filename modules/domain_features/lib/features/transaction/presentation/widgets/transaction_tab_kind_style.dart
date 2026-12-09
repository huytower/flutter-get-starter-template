import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../get_x/transaction_controller.dart';

extension TransactionTabKindStyle on TransactionTabKind {
  String label(BuildContext context) => switch (this) {
    TransactionTabKind.expense => el.tr(PrjLocaleKeys.transaction_expense_slip),
    TransactionTabKind.income => el.tr(PrjLocaleKeys.transaction_income_slip),
    TransactionTabKind.investment => el.tr(
      PrjLocaleKeys.transaction_investment,
    ),
    TransactionTabKind.borrow => el.tr(PrjLocaleKeys.liability_title),
    TransactionTabKind.lend => el.tr(PrjLocaleKeys.liability_lend),
  };

  Color color(BuildContext context) => switch (this) {
    TransactionTabKind.expense => context.expenseAccent,
    TransactionTabKind.income => context.incomeAccent,
    TransactionTabKind.investment => context.investmentAccent,
    TransactionTabKind.borrow => context.borrowAccent,
    TransactionTabKind.lend => context.lendAccent,
  };
}
