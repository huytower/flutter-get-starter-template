import '../../../../core/exchange_rates/currency_conversion_service.dart';
import '../../../budget_limit/domain/entities/budget_anomaly_entity.dart';
import '../../../budget_limit/domain/entities/budget_insights_entity.dart';
import '../../../transaction/domain/entities/cash_flow_entity.dart';
import '../entities/financial_runway_entity.dart';

/// Converts the VND figures the advice prompt is built from into the user's
/// display currency. A failed conversion keeps the original amount.
class AiAdviceCurrencyConverter {
  const AiAdviceCurrencyConverter._();

  static Future<CashFlowEntity?> cashFlow(
    CashFlowEntity? cashFlow,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (cashFlow == null) return null;

    if (targetCurrency.toUpperCase() == 'VND') {
      return cashFlow;
    }

    final incomeResult = await conversionService.convertAmount(
      amount: cashFlow.income,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final expenseResult = await conversionService.convertAmount(
      amount: cashFlow.expense,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtInflowResult = await conversionService.convertAmount(
      amount: cashFlow.debtInflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtOutflowResult = await conversionService.convertAmount(
      amount: cashFlow.debtOutflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final investmentInflowResult = await conversionService.convertAmount(
      amount: cashFlow.investmentInflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final investmentOutflowResult = await conversionService.convertAmount(
      amount: cashFlow.investmentOutflow,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );

    return CashFlowEntity(
      income: incomeResult.tryGetSuccess() ?? cashFlow.income,
      expense: expenseResult.tryGetSuccess() ?? cashFlow.expense,
      debtInflow: debtInflowResult.tryGetSuccess() ?? cashFlow.debtInflow,
      debtOutflow: debtOutflowResult.tryGetSuccess() ?? cashFlow.debtOutflow,
      investmentInflow:
          investmentInflowResult.tryGetSuccess() ?? cashFlow.investmentInflow,
      investmentOutflow:
          investmentOutflowResult.tryGetSuccess() ?? cashFlow.investmentOutflow,
    );
  }

  static Future<List<BudgetAnomalyEntity>> anomalies(
    List<BudgetAnomalyEntity> anomalies,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (anomalies.isEmpty || targetCurrency.toUpperCase() == 'VND') {
      return anomalies;
    }

    final converted = <BudgetAnomalyEntity>[];
    for (final anomaly in anomalies) {
      final thisMonthResult = await conversionService.convertAmount(
        amount: anomaly.thisMonthSpend,
        fromCurrency: 'VND',
        toCurrency: targetCurrency,
      );
      final avgResult = await conversionService.convertAmount(
        amount: anomaly.avgPrevMonths.round(),
        fromCurrency: 'VND',
        toCurrency: targetCurrency,
      );

      final convertedAnomaly = BudgetAnomalyEntity(
        budgetName: anomaly.budgetName,
        thisMonthSpend:
            thisMonthResult.tryGetSuccess() ?? anomaly.thisMonthSpend,
        avgPrevMonths:
            avgResult.tryGetSuccess()?.toDouble() ?? anomaly.avgPrevMonths,
      );
      converted.add(convertedAnomaly);
    }
    return converted;
  }

  static Future<BudgetInsightsEntity?> insights(
    BudgetInsightsEntity? insights,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (insights == null) return null;

    if (targetCurrency.toUpperCase() == 'VND') {
      return insights;
    }

    final deficitAmountResult = await conversionService.convertAmount(
      amount: insights.deficitAmount,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtInflowAmountResult = await conversionService.convertAmount(
      amount: insights.debtInflowAmount,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final debtOutflowAmountResult = await conversionService.convertAmount(
      amount: insights.debtOutflowAmount,
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );

    final convertedPacingWarnings = <BudgetPacingWarning>[];
    for (final warning in insights.pacingWarnings) {
      final suggestedResult = await conversionService.convertAmount(
        amount: warning.suggestedDailySpend,
        fromCurrency: 'VND',
        toCurrency: targetCurrency,
      );
      convertedPacingWarnings.add(
        BudgetPacingWarning(
          budgetName: warning.budgetName,
          categoryNameKey: warning.categoryNameKey,
          status: warning.status,
          daysRemaining: warning.daysRemaining,
          suggestedDailySpend:
              suggestedResult.tryGetSuccess() ?? warning.suggestedDailySpend,
        ),
      );
    }

    return BudgetInsightsEntity(
      pacingWarnings: convertedPacingWarnings,
      penaltyWarnings: insights.penaltyWarnings,
      hasDeficit: insights.hasDeficit,
      deficitAmount:
          deficitAmountResult.tryGetSuccess() ?? insights.deficitAmount,
      anomalyCount: insights.anomalyCount,
      hasInflowDebtDriven: insights.hasInflowDebtDriven,
      debtInflowAmount:
          debtInflowAmountResult.tryGetSuccess() ?? insights.debtInflowAmount,
      debtInflowPercent: insights.debtInflowPercent,
      hasOutflowDebtDriven: insights.hasOutflowDebtDriven,
      debtOutflowAmount:
          debtOutflowAmountResult.tryGetSuccess() ?? insights.debtOutflowAmount,
      debtOutflowPercent: insights.debtOutflowPercent,
    );
  }

  static Future<FinancialRunwayEntity?> runway(
    FinancialRunwayEntity? runway,
    String targetCurrency,
    CurrencyConversionService conversionService,
  ) async {
    if (runway == null) return null;

    if (targetCurrency.toUpperCase() == 'VND') {
      return runway;
    }

    final averageExpenseResult = await conversionService.convertAmount(
      amount: runway.averageMonthlyExpense.round(),
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );
    final fixedCostResult = await conversionService.convertAmount(
      amount: runway.fixedMonthlyCost.round(),
      fromCurrency: 'VND',
      toCurrency: targetCurrency,
    );

    return FinancialRunwayEntity(
      months: runway.months,
      days: runway.days,
      message: runway.message,
      totalBalance: runway.totalBalance,
      averageMonthlyExpense:
          averageExpenseResult.tryGetSuccess()?.toDouble() ??
          runway.averageMonthlyExpense,
      fixedMonthlyCost:
          fixedCostResult.tryGetSuccess()?.toDouble() ??
          runway.fixedMonthlyCost,
      status: runway.status,
    );
  }
}
