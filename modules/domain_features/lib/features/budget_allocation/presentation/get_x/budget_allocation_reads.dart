import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../budget_limit/domain/entities/budget_insights_entity.dart';
import '../../../budget_limit/domain/usecases/get_budget_insights_usecase.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';
import '../../../liability/domain/usecases/get_liability_balances_usecase.dart';

/// The two reads the allocation page makes beside wallets and budgets: what is
/// owed or lent, and the budget insights panel.
@injectable
class BudgetAllocationReads {
  BudgetAllocationReads(this._getLiabilityBalances, this._getBudgetInsights);

  final GetLiabilityBalancesUseCase _getLiabilityBalances;
  final GetBudgetInsightsUseCase _getBudgetInsights;

  Future<Result<List<LiabilityBalanceEntity>, CcFailure>> liabilityBalances() =>
      _getLiabilityBalances();

  Future<Result<BudgetInsightsEntity, CcFailure>> insights() =>
      _getBudgetInsights();
}
