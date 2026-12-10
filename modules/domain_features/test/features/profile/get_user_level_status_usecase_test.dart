import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/user_level_status_entity.dart';
import 'package:domain_features/features/budget_limit/domain/entities/budget_limit_entity.dart';
import 'package:domain_features/features/budget_limit/domain/repositories/budget_limit_repository.dart';
import 'package:domain_features/features/profile/domain/entities/profile_settings_entity.dart';
import 'package:domain_features/features/profile/domain/repositories/profile_repository.dart';
import 'package:domain_features/features/profile/user_level/domain/usecases/get_user_level_status_usecase.dart';
import 'package:domain_features/features/reconciliation/domain/entities/reconciliation_entity.dart';
import 'package:domain_features/features/reconciliation/domain/usecases/get_reconciliation_history_usecase.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Profile implements ProfileRepository {
  _Profile(this.settings);
  ProfileSettingsEntity settings;
  int saves = 0;

  @override
  Future<ProfileSettingsEntity> getSettings() async => settings;

  @override
  Future<void> saveSettings(ProfileSettingsEntity value) async {
    saves++;
    settings = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _History implements GetReconciliationHistoryUseCase {
  _History(this.result);
  final Result<List<ReconciliationEntity>, CcFailure> result;

  @override
  Future<Result<List<ReconciliationEntity>, CcFailure>> call() async => result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetLimitRepository {
  _Budgets(this.result);
  final Result<List<BudgetLimitEntity>, CcFailure> result;

  @override
  Future<Result<List<BudgetLimitEntity>, CcFailure>> getBudgets({
    bool activeOnly = false,
  }) async => result;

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

/// One reconciliation per Sunday starting [first], [count] weeks in a row.
List<ReconciliationEntity> _weeklyHistory(DateTime first, int count) => [
  for (var i = 0; i < count; i++)
    ReconciliationEntity(
      id: 'r$i',
      year: 2026,
      week: i + 1,
      systemTotal: 0,
      actualTotal: 0,
      difference: 0,
      allocations: const [],
      adjustmentTransactionIds: const [],
      date: first.add(Duration(days: 7 * i)),
    ),
];

List<BudgetLimitEntity> _fixedBudgets(int count) => [
  for (var i = 0; i < count; i++)
    BudgetLimitEntity(
      id: 'b$i',
      categoryId: 'c$i',
      name: 'Budget $i',
      limit: 1000,
      hasFixedPrice: true,
    ),
];

TransactionEntity _txn(String type, int amount) => TransactionEntity(
  id: '$type$amount',
  type: type,
  amount: amount,
  category: 'x',
  date: DateTime.now(),
  walletId: 'w',
);

final _anchor = DateTime(2020);
// A Sunday; the default audit day index is 6 (Sunday).
final _firstSunday = DateTime(2026, 1, 4, 12);

GetUserLevelStatusUseCase _build({
  required _Profile profile,
  List<ReconciliationEntity> history = const [],
  Result<List<ReconciliationEntity>, CcFailure>? historyResult,
  List<BudgetLimitEntity> budgets = const [],
  Result<List<BudgetLimitEntity>, CcFailure>? budgetsResult,
  List<TransactionEntity> transactions = const [],
  Result<List<TransactionEntity>, CcFailure>? transactionsResult,
}) => GetUserLevelStatusUseCase(
  _History(historyResult ?? Success(history)),
  _Budgets(budgetsResult ?? Success(budgets)),
  _Transactions(transactionsResult ?? Success(transactions)),
  profile,
);

void main() {
  ProfileSettingsEntity settings({
    List<String> guideline = const [],
    bool vip = false,
    int highest = 1,
  }) => ProfileSettingsEntity(
    levelFeatureAnchorAt: _anchor,
    completedGuidelineTaskIds: guideline,
    hasVipSwitch: vip,
    highestUserLevelReached: highest,
  );

  group('GetUserLevelStatusUseCase', () {
    test('a new user is level 1 with nothing earned', () async {
      final profile = _Profile(settings());

      final status = (await _build(profile: profile).call()).tryGetSuccess()!;

      expect(status.level, 1);
      expect(status.reconciliationStreak, 0);
      expect(status.hasMinBudgets, isFalse);
      expect(status.hasPositiveCashFlow, isFalse);
      expect(profile.saves, 0);
    });

    test('level 2 needs the LV1 guideline tasks and a streak of 2', () async {
      const tasks = UserLevelStatusEntity.lv1GuidelineTaskIds;
      final profile = _Profile(settings(guideline: tasks));

      final status = (await _build(
        profile: profile,
        history: _weeklyHistory(_firstSunday, 2),
      ).call()).tryGetSuccess()!;

      expect(status.reconciliationStreak, 2);
      expect(status.level, 2);
      expect(profile.settings.highestUserLevelReached, 2);
    });

    test('a streak of 2 without the guideline tasks stays level 1', () async {
      final profile = _Profile(settings());

      final status = (await _build(
        profile: profile,
        history: _weeklyHistory(_firstSunday, 2),
      ).call()).tryGetSuccess()!;

      expect(status.level, 1);
    });

    test('a missed week breaks the run', () async {
      final profile = _Profile(settings());
      final history = [
        ..._weeklyHistory(_firstSunday, 1),
        ..._weeklyHistory(_firstSunday.add(const Duration(days: 14)), 1),
      ];

      final status = (await _build(
        profile: profile,
        history: history,
      ).call()).tryGetSuccess()!;

      expect(status.reconciliationStreak, 1);
    });

    test('reconciliations before the anchor do not count', () async {
      final profile = _Profile(
        settings().copyWith(levelFeatureAnchorAt: DateTime(2026, 6)),
      );

      final status = (await _build(
        profile: profile,
        history: _weeklyHistory(_firstSunday, 4),
      ).call()).tryGetSuccess()!;

      expect(status.reconciliationStreak, 0);
    });

    test(
      'level 3 needs streak 4, 3 fixed budgets and positive cash flow',
      () async {
        final profile = _Profile(settings());
        final base = (
          history: _weeklyHistory(_firstSunday, 4),
          budgets: _fixedBudgets(UserLevelStatusEntity.lv3RequiredBudgets),
          transactions: [
            _txn(TransactionType.income, 500),
            _txn(TransactionType.expense, 200),
          ],
        );

        final status = (await _build(
          profile: profile,
          history: base.history,
          budgets: base.budgets,
          transactions: base.transactions,
        ).call()).tryGetSuccess()!;

        expect(status.level, 3);
        expect(status.fixedBudgetCount, 3);
        expect(status.hasPositiveCashFlow, isTrue);
      },
    );

    test('level 3 is refused when the month is in deficit', () async {
      final profile = _Profile(settings());

      final status = (await _build(
        profile: profile,
        history: _weeklyHistory(_firstSunday, 4),
        budgets: _fixedBudgets(3),
        transactions: [
          _txn(TransactionType.income, 100),
          _txn(TransactionType.expense, 200),
        ],
      ).call()).tryGetSuccess()!;

      expect(status.hasPositiveCashFlow, isFalse);
      expect(status.level, lessThan(3));
    });

    test('only budgets with a fixed price count toward level 3', () async {
      final profile = _Profile(settings());
      final budgets = [
        ..._fixedBudgets(2),
        const BudgetLimitEntity(
          id: 'flex',
          categoryId: 'c',
          name: 'Flexible',
          limit: 1,
        ),
      ];

      final status = (await _build(
        profile: profile,
        budgets: budgets,
      ).call()).tryGetSuccess()!;

      expect(status.fixedBudgetCount, 2);
      expect(status.hasMinBudgets, isFalse);
    });

    test('a level once reached is never lost', () async {
      final profile = _Profile(settings(highest: 3));

      final status = (await _build(profile: profile).call()).tryGetSuccess()!;

      expect(status.level, 3);
      expect(profile.saves, 0);
    });

    test('VIP shows level 3 without recording it as earned', () async {
      final profile = _Profile(settings(vip: true));

      final status = (await _build(profile: profile).call()).tryGetSuccess()!;

      expect(status.level, 3);
      expect(status.hasVip, isTrue);
      expect(profile.settings.highestUserLevelReached, 1);
    });

    test('a failing history, budget or transaction read is returned', () async {
      const failure = CcServerFailure('boom');

      final history = await _build(
        profile: _Profile(settings()),
        historyResult: const Error(failure),
      ).call();
      final budgets = await _build(
        profile: _Profile(settings()),
        budgetsResult: const Error(failure),
      ).call();
      final transactions = await _build(
        profile: _Profile(settings()),
        transactionsResult: const Error(failure),
      ).call();

      expect(history.tryGetError(), failure);
      expect(budgets.tryGetError(), failure);
      expect(transactions.tryGetError(), failure);
    });
  });
}
