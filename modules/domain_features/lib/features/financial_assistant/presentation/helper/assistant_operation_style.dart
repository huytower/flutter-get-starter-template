import 'package:flutter/material.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/domain/entities/transaction_entity.dart';

extension AssistantOperationStyle on BuildContext {
  Color assistantOperationColor(String type) => switch (type) {
    TransactionType.investmentOut => investmentAccent,
    TransactionType.investmentReturn => investmentAccent.secondaryShade,
    TransactionType.debtBorrow => borrowAccent,
    TransactionType.debtRepay => borrowAccent.secondaryShade,
    TransactionType.debtLend => lendAccent,
    TransactionType.debtCollect => lendAccent.secondaryShade,
    TransactionType.income => incomeAccent,
    _ => expenseAccent,
  };
}
