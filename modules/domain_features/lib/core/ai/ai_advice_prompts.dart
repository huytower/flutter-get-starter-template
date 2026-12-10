import '../../features/budget_limit/domain/entities/budget_anomaly_entity.dart';
import '../../features/budget_limit/domain/entities/budget_insights_entity.dart';
import '../../features/budget_limit/domain/entities/budget_limit_stats_entity.dart';
import '../../features/report/domain/entities/financial_runway_entity.dart';
import '../../features/transaction/domain/entities/cash_flow_entity.dart';
import '../constant/currency_constants.dart';

/// Prompt text for the Report page's AI financial advice.
abstract final class AiAdvicePrompts {
  static String financialAdvice({
    required CashFlowEntity? cashFlow,
    required BudgetInsightsEntity? insights,
    required List<BudgetAnomalyEntity> anomalies,
    required FinancialRunwayEntity? runway,
    required String Function(int vndAmount) formatMoney,
    required String language,
    String currencyCode = CurrencyConstants.defaultCurrencyCode,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        'You are a personal financial advisor for an expense-tracking app. '
        "Based on the user's data for this month below, return separate "
        'advice sections, each with a "status" of good, normal or bad, and a '
        '"text" of brief content (1-3 sentences) written in $language, in '
        'plain prose (NO markdown, NO bullet points, NO * symbols). Write '
        'every "text" in $language whatever language the data below is in, '
        'but keep budget and category names as written.',
      )
      ..writeln(
        'Each section also has "highlights": the 1-3 most important words or '
        'phrases in its "text" to emphasize for the user (amounts, % rates, '
        'category names, key actions). Each must be copied EXACTLY, character '
        'for character, from "text" (same spelling, same letter case), at '
        'most 6 words each, with no duplicates. Use an empty array if nothing '
        'stands out.',
      )
      ..writeln()
      ..writeln(
        'Choose the 2-4 sections that best fit the data from the types below '
        '(skip types that do not apply):',
      )
      ..writeln(
        '- A remark on unusual spending compared with the last 3 months: '
        'status="bad" if an anomaly is found, status="good" if there is none.',
      )
      ..writeln(
        '- If income does not cover spending (deficit): 1-2 specific, '
        'realistic strategies to increase income to cover the deficit, '
        'status="bad".',
      )
      ..writeln(
        '- Tips to optimize spending and encourage positive financial '
        'behavior (saving, planned spending): status="normal" for neutral '
        'advice, status="good" if the situation is healthy and this is praise '
        '- do not create needless worry when nothing is wrong.',
      )
      ..writeln()
      ..writeln('The total length of all sections is about 120-200 words.')
      ..writeln()
      ..writeln(
        "The user's currency: $currencyCode. Every amount below is already "
        'formatted in this currency; keep the symbol and format as written '
        'when quoting.',
      )
      ..writeln("This month's data:");

    if (cashFlow != null) {
      final incomeStr = formatMoney(cashFlow.income);
      final expenseStr = formatMoney(cashFlow.expense);
      final debtInflowStr = formatMoney(cashFlow.debtInflow);
      final debtOutflowStr = formatMoney(cashFlow.debtOutflow);
      final investInflowStr = formatMoney(cashFlow.investmentInflow);
      final investOutflowStr = formatMoney(cashFlow.investmentOutflow);
      final opNetStr = formatMoney(cashFlow.operatingNet);
      final netStr = formatMoney(cashFlow.net);

      buffer.writeln(
        '- Income: $incomeStr. '
        'Spending: $expenseStr. '
        'Borrowed/debt collected (inflow): $debtInflowStr. '
        'Lent/debt repaid (outflow): $debtOutflowStr. '
        'Investment returns (inflow): $investInflowStr. '
        'Investment capital (outflow): $investOutflowStr. '
        'Income minus spending: $opNetStr '
        '(${cashFlow.hasDeficit ? "deficit" : "surplus"}). '
        'Total net cash flow: $netStr.',
      );
      if (cashFlow.hasInflowDebtDriven) {
        buffer.writeln(
          '- Note: ${cashFlow.debtInflowPercent}% of the money received this '
          'month comes from debt (borrowing or debt collection), not real income.',
        );
      }
      if (cashFlow.hasOutflowDebtDriven) {
        buffer.writeln(
          '- Note: ${cashFlow.debtOutflowPercent}% of the money paid out this '
          'month is lending or debt repayment, not regular spending.',
        );
      }
    } else {
      buffer.writeln('- No income or spending data this month.');
    }

    final pacingWarnings = insights?.pacingWarnings ?? const [];
    final penaltyWarnings = insights?.penaltyWarnings ?? const [];
    if (pacingWarnings.isEmpty && penaltyWarnings.isEmpty) {
      buffer.writeln('- Budget warnings: none.');
    } else {
      buffer.writeln('- Budget warnings:');
      for (final w in pacingWarnings) {
        final spendStr = formatMoney(w.suggestedDailySpend);
        buffer.writeln(
          '  + ${w.budgetName}: ${w.daysRemaining} days left, should spend '
          '≤ $spendStr/day.',
        );
      }
      for (final w in penaltyWarnings) {
        buffer.writeln(
          '  + ${w.budgetName}: exceeded ${_penaltyTierLabel(w.tier)} of the '
          'limit (${w.percentUsed}% used).',
        );
      }
    }

    if (anomalies.isEmpty) {
      buffer.writeln('- Unusual spending: none.');
    } else {
      buffer.writeln('- Unusual spending:');
      for (final a in anomalies) {
        final spendStr = formatMoney(a.thisMonthSpend);
        final avgStr = formatMoney(a.avgPrevMonths.round());
        buffer.writeln(
          '  + ${a.budgetName}: $spendStr '
          'this month vs an average of '
          '$avgStr over the previous 3 months.',
        );
      }
    }

    if (runway != null) {
      final burnStr = formatMoney(runway.monthlyBurn.round());
      buffer.writeln(
        '- Financial safety (runway): ${runway.months} months '
        '${runway.days} days (${_runwayStatusLabel(runway.status)}), average '
        'or fixed monthly spending: '
        '$burnStr.',
      );
    } else {
      buffer.writeln('- No financial safety (runway) data.');
    }

    return buffer.toString();
  }

  static String fieldAdviceText(String language) =>
      'Short advice text for this section (1-3 sentences) in $language, '
      'plain prose, no markdown.';

  static String _penaltyTierLabel(BudgetPenaltyTier tier) {
    switch (tier) {
      case BudgetPenaltyTier.tier120:
        return '120%';
      case BudgetPenaltyTier.tier150:
        return '150%';
      case BudgetPenaltyTier.tier200:
        return '200%';
      case BudgetPenaltyTier.none:
        return '';
    }
  }

  static String _runwayStatusLabel(FinancialRunwayStatus? status) {
    switch (status) {
      case FinancialRunwayStatus.excellent:
        return 'excellent';
      case FinancialRunwayStatus.good:
        return 'good';
      case FinancialRunwayStatus.safe:
        return 'safe';
      case FinancialRunwayStatus.caution:
        return 'caution';
      case FinancialRunwayStatus.insufficient:
        return 'insufficient data';
      case null:
        return 'unknown';
    }
  }
}
