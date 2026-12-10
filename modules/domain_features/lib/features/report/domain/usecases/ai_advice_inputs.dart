import 'package:injectable/injectable.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../../budget_limit/domain/entities/budget_anomaly_entity.dart';
import '../../../budget_limit/domain/entities/budget_insights_entity.dart';
import '../../../budget_limit/domain/usecases/get_budget_anomalies_usecase.dart';
import '../../../budget_limit/domain/usecases/get_budget_insights_usecase.dart';
import '../../../transaction/domain/entities/cash_flow_entity.dart';
import '../../../transaction/domain/usecases/get_monthly_cash_flow_usecase.dart';
import '../entities/financial_runway_entity.dart';
import 'get_financial_runway_usecase.dart';

/// The figures the AI advice prompt is built from. A failed read is null for
/// that one input rather than blocking the advice.
typedef AiAdviceFigures = ({
  BudgetInsightsEntity? insights,
  List<BudgetAnomalyEntity>? anomalies,
  FinancialRunwayEntity? runway,
  CashFlowEntity? cashFlow,
});

/// Reads the four sources of the AI advice in parallel.
@lazySingleton
class AiAdviceInputs {
  AiAdviceInputs(
    this._getInsights,
    this._getAnomalies,
    this._getRunway,
    this._getCashFlow,
  );

  final GetBudgetInsightsUseCase _getInsights;
  final GetBudgetAnomaliesUseCase _getAnomalies;
  final GetFinancialRunwayUseCase _getRunway;
  final GetMonthlyCashFlowUseCase _getCashFlow;

  Future<AiAdviceFigures> load() async {
    final results = await Future.wait([
      _getInsights.call(),
      _getAnomalies.call(),
      _getRunway.call(),
      _getCashFlow.call(),
    ]);
    return (
      insights: (results[0] as Result<BudgetInsightsEntity, dynamic>)
          .tryGetSuccess(),
      anomalies: (results[1] as Result<List<BudgetAnomalyEntity>, dynamic>)
          .tryGetSuccess(),
      runway: (results[2] as Result<FinancialRunwayEntity, dynamic>)
          .tryGetSuccess(),
      cashFlow: (results[3] as Result<CashFlowEntity, dynamic>).tryGetSuccess(),
    );
  }
}
