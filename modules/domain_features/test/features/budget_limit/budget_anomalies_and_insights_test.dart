import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/budget/budget_pacing_helper.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/budget_limit/domain/entities/budget_limit_entity.dart';
import 'package:domain_features/features/budget_limit/domain/entities/budget_limit_stats_entity.dart';
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_anomalies_usecase.dart';
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_insights_usecase.dart';
import 'package:domain_features/features/budget_limit/domain/usecases/get_budget_limit_stats_usecase.dart';
import 'package:domain_features/features/transaction/domain/entities/cash_flow_entity.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/transaction/domain/usecases/get_monthly_cash_flow_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Stats implements GetBudgetLimitStatsUseCase {
  _Stats(this.result);
  final Result<List<BudgetLimitStatsEntity>, CcFailure> result;

  @override
  Future<Result<List<BudgetLimitStatsEntity>, CcFailure>> call() async =>
      result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  _Transactions(this.result);
  final Result<List<TransactionEntity>, CcFailure> result;

  @override
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByPeriod(
    DateTime start,
    DateTime end,
  ) async => result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CashFlow implements GetMonthlyCashFlowUseCase {
  _CashFlow(this.result);
  final Result<CashFlowEntity, CcFailure> result;

  @override
  Future<Result<CashFlowEntity, CcFailure>> call() async => result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

BudgetLimitStatsEntity _stat(
  String id,
  int spent, {
  int limit = 1000,
  String categoryId = 'c',
}) => BudgetLimitStatsEntity(
  budget: BudgetLimitEntity(
    id: id,
    categoryId: categoryId,
    name: 'Budget $id',
    limit: limit,
  ),
  spent: spent,
);

TransactionEntity _expense(String categoryId, int amount, DateTime date) =>
    TransactionEntity(
      id: '$categoryId$amount${date.millisecondsSinceEpoch}',
      type: TransactionType.expense,
      amount: amount,
      category: 'x',
      categoryId: categoryId,
      date: date,
      walletId: 'w',
    );

void main() {
  final now = DateTime.now();

  group('GetBudgetAnomaliesUseCase', () {
    GetBudgetAnomaliesUseCase build(
      List<BudgetLimitStatsEntity> stats,
      List<TransactionEntity> history,
    ) => GetBudgetAnomaliesUseCase(
      _Stats(Success(stats)),
      _Transactions(Success(history)),
    );

    test('no budgets means no anomalies', () async {
      final result = await build(const [], const []).call();

      expect(result.tryGetSuccess(), isEmpty);
    });

    test('spend above 1.5x last month is flagged', () async {
      final lastMonth = DateTime(now.year, now.month - 1, 15);

      final result = await build(
        [_stat('b', 200)],
        [_expense('c', 100, lastMonth)],
      ).call();

      final anomalies = result.tryGetSuccess()!;
      expect(anomalies, hasLength(1));
      expect(anomalies.single.budgetName, 'Budget b');
      expect(anomalies.single.avgPrevMonths, 100);
      expect(anomalies.single.thisMonthSpend, 200);
    });

    test('spend at exactly 1.5x is not flagged', () async {
      final lastMonth = DateTime(now.year, now.month - 1, 15);

      final result = await build(
        [_stat('b', 150)],
        [_expense('c', 100, lastMonth)],
      ).call();

      expect(result.tryGetSuccess(), isEmpty);
    });

    test('a category with no history is never flagged', () async {
      final result = await build([_stat('b', 5000)], const []).call();

      expect(result.tryGetSuccess(), isEmpty);
    });

    test('the average spans only the months that hold data', () async {
      final threeMonthsAgo = DateTime(now.year, now.month - 3, 15);

      // 300 over 3 months of span = 100 a month, so 160 is a spike.
      final spike = await build(
        [_stat('b', 160)],
        [_expense('c', 300, threeMonthsAgo)],
      ).call();
      expect(spike.tryGetSuccess(), hasLength(1));
      expect(spike.tryGetSuccess()!.single.avgPrevMonths, 100);
    });

    test('other categories and this month are ignored', () async {
      final lastMonth = DateTime(now.year, now.month - 1, 15);

      final result = await build(
        [_stat('b', 500)],
        [
          _expense('other', 100, lastMonth),
          _expense('c', 100, DateTime(now.year, now.month, 1)),
        ],
      ).call();

      expect(result.tryGetSuccess(), isEmpty);
    });

    test('a failing stats or transaction read is returned', () async {
      const failure = CcServerFailure('boom');

      final stats = await GetBudgetAnomaliesUseCase(
        _Stats(const Error(failure)),
        _Transactions(const Success([])),
      ).call();
      final txns = await GetBudgetAnomaliesUseCase(
        _Stats(Success([_stat('b', 1)])),
        _Transactions(const Error(failure)),
      ).call();

      expect(stats.tryGetError(), failure);
      expect(txns.tryGetError(), failure);
    });
  });

  group('GetBudgetInsightsUseCase', () {
    GetBudgetInsightsUseCase build({
      required List<BudgetLimitStatsEntity> stats,
      Result<CashFlowEntity, CcFailure>? cashFlow,
      List<TransactionEntity> history = const [],
    }) => GetBudgetInsightsUseCase(
      _Stats(Success(stats)),
      _CashFlow(
        cashFlow ?? const Success(CashFlowEntity(income: 0, expense: 0)),
      ),
      GetBudgetAnomaliesUseCase(
        _Stats(Success(stats)),
        _Transactions(Success(history)),
      ),
    );

    test('safe budgets produce nothing to report', () async {
      final result = await build(stats: [_stat('a', 100)]).call();

      final insights = result.tryGetSuccess()!;
      expect(insights.hasAnything, isFalse);
      expect(insights.pacingWarnings, isEmpty);
      expect(insights.penaltyWarnings, isEmpty);
    });

    test('near-limit and over-limit budgets get pacing warnings', () async {
      final result = await build(
        stats: [_stat('safe', 100), _stat('near', 850), _stat('over', 1300)],
      ).call();

      final insights = result.tryGetSuccess()!;
      expect(insights.pacingWarnings.map((w) => w.budgetName), [
        'Budget near',
        'Budget over',
      ]);
      final near = insights.pacingWarnings.first;
      expect(near.daysRemaining, daysRemainingInMonth());
      expect(
        near.suggestedDailySpend,
        suggestedDailySpend(150, near.daysRemaining),
      );
      // Over the limit there is no daily allowance left.
      expect(insights.pacingWarnings.last.suggestedDailySpend, 0);
    });

    test('only 120% and above reach the penalty list', () async {
      final result = await build(
        stats: [_stat('over', 1100), _stat('tier', 1300)],
      ).call();

      final penalties = result.tryGetSuccess()!.penaltyWarnings;
      expect(penalties, hasLength(1));
      expect(penalties.single.budgetName, 'Budget tier');
      expect(penalties.single.percentUsed, 130);
    });

    test('a monthly deficit is reported with its size', () async {
      final result = await build(
        stats: const [],
        cashFlow: const Success(CashFlowEntity(income: 100, expense: 350)),
      ).call();

      final insights = result.tryGetSuccess()!;
      expect(insights.hasDeficit, isTrue);
      expect(insights.deficitAmount, 250);
    });

    test('a failing cash flow read falls back to no deficit', () async {
      final result = await build(
        stats: const [],
        cashFlow: const Error(CcServerFailure('boom')),
      ).call();

      final insights = result.tryGetSuccess()!;
      expect(insights.hasDeficit, isFalse);
      expect(insights.deficitAmount, 0);
    });

    test('anomalies are counted', () async {
      final lastMonth = DateTime(now.year, now.month - 1, 15);

      final result = await build(
        stats: [_stat('b', 200)],
        history: [_expense('c', 100, lastMonth)],
      ).call();

      expect(result.tryGetSuccess()!.anomalyCount, 1);
    });

    test('a failing stats read is returned', () async {
      const failure = CcServerFailure('boom');

      final result = await GetBudgetInsightsUseCase(
        _Stats(const Error(failure)),
        _CashFlow(const Success(CashFlowEntity(income: 0, expense: 0))),
        GetBudgetAnomaliesUseCase(
          _Stats(const Success([])),
          _Transactions(const Success([])),
        ),
      ).call();

      expect(result.tryGetError(), failure);
    });
  });
}
