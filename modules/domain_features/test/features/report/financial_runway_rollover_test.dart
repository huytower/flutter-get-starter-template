import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/budget_limit/domain/entities/budget_limit_entity.dart';
import 'package:domain_features/features/budget_limit/domain/repositories/budget_limit_repository.dart';
import 'package:domain_features/features/report/domain/usecases/get_financial_runway_usecase.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/wallet/domain/entities/wallet_balance_entity.dart';
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_balances_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Balances implements GetWalletBalancesUseCase {
  _Balances(this.balance);
  final int balance;

  @override
  Future<Result<List<WalletBalanceEntity>, CcFailure>> call() async => Success([
    WalletBalanceEntity(
      wallet: WalletEntity(
        id: 'cash',
        name: 'Cash',
        balance: 0,
        iconCode: 0,
        type: WalletType.cash,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      bookBalance: balance,
    ),
  ]);
}

/// One expense of [monthlySpend] in the current month, so the average monthly
/// expense is exactly [monthlySpend].
class _Transactions implements TransactionRepository {
  _Transactions(this.monthlySpend);
  final int monthlySpend;

  @override
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByPeriod(
    DateTime start,
    DateTime end,
  ) async => Success([
    TransactionEntity(
      id: 't',
      type: TransactionType.expense,
      amount: monthlySpend,
      category: 'Food',
      date: DateTime.now(),
      walletId: 'cash',
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetLimitRepository {
  @override
  Future<Result<List<BudgetLimitEntity>, CcFailure>> getBudgets({
    bool activeOnly = true,
  }) async => const Success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<({int months, int days})> runway(int balance) async {
    final result = await GetFinancialRunwayUseCase(
      _Transactions(1000),
      _Balances(balance),
      _Budgets(),
    )();
    final entity = result.tryGetSuccess()!;
    return (months: entity.months, days: entity.days);
  }

  test('a whole number of months has no extra days', () async {
    final r = await runway(3000);
    expect((r.months, r.days), (3, 0));
  });

  test('a fraction is shown as days of a 30-day month', () async {
    final r = await runway(2500);
    expect((r.months, r.days), (2, 15));
  });

  test('2.99 months rolls into the next month, never "30 days"', () async {
    final almost = await runway(2980);
    expect((almost.months, almost.days), (2, 29));

    final rolled = await runway(2990);
    expect((rolled.months, rolled.days), (3, 0));
  });

  test('days are always below 30', () async {
    for (var balance = 1000; balance < 5000; balance += 37) {
      expect((await runway(balance)).days, lessThan(30));
    }
  });
}
