import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/contracts/financial_refresh_provider.dart';
import '../../../../core/contracts/guideline_provider.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../../notification/domain/usecases/check_budget_threshold_usecase.dart';

@injectable
class AssistantSaveEffects {
  const AssistantSaveEffects(this._refresh, this._guideline, this._threshold);

  final FinancialRefreshProvider _refresh;
  final GuidelineProvider _guideline;
  final CheckBudgetThresholdUseCase _threshold;

  Future<void> call(TransactionEntity transaction) async {
    if (transaction.type == TransactionType.expense) {
      unawaited(
        _threshold.call(
          categoryId: transaction.categoryId,
          transactionAmount: transaction.amount,
        ),
      );
      unawaited(_guideline.completeTask('first_transaction'));
    }
    if (transaction.hasInvestmentActivity)
      unawaited(_guideline.completeTask('investment'));
    if (transaction.hasDebtActivity)
      unawaited(_guideline.completeTask('liability'));
    await _refresh.refreshAllLoaded();
  }
}
