import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/report/domain/report_range.dart';
import 'package:domain_features/features/report/domain/usecases/get_investment_trend_usecase.dart';
import 'package:domain_features/features/report/domain/usecases/get_liability_trend_usecase.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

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

TransactionEntity _txn(
  String id,
  String type,
  int amount, {
  String walletId = 'w',
  String? investmentWalletId,
  DateTime? deletedAt,
}) => TransactionEntity(
  id: id,
  type: type,
  amount: amount,
  category: 'x',
  categoryId: '',
  date: DateTime.now(),
  walletId: walletId,
  investmentWalletId: investmentWalletId,
  deletedAt: deletedAt,
);

GetInvestmentTrendUseCase _investment(List<TransactionEntity> transactions) =>
    GetInvestmentTrendUseCase(_Transactions(Success(transactions)));

GetLiabilityTrendUseCase _liability(List<TransactionEntity> transactions) =>
    GetLiabilityTrendUseCase(_Transactions(Success(transactions)));

void main() {
  group('GetInvestmentTrendUseCase', () {
    test(
      'contributions are the expense slot, returns the income slot',
      () async {
        final result = await _investment([
          _txn('1', TransactionType.investmentOut, 700),
          _txn('2', TransactionType.investmentReturn, 300),
        ]).call(range: ReportRange.weekly);

        final data = result.tryGetSuccess()!;
        expect(data.totalExpense, 700);
        expect(data.totalIncome, 300);
      },
    );

    test('the investmentIn mirror leg is not counted twice', () async {
      final result = await _investment([
        _txn('1', TransactionType.investmentOut, 500),
        _txn('2', TransactionType.investmentIn, 500),
      ]).call(range: ReportRange.weekly);

      final data = result.tryGetSuccess()!;
      expect(data.totalExpense, 500);
      expect(data.transactions.map((t) => t.id), ['1']);
    });

    test('ignores other types and soft-deleted rows', () async {
      final result = await _investment([
        _txn('1', TransactionType.investmentOut, 100),
        _txn('2', TransactionType.expense, 999),
        _txn(
          '3',
          TransactionType.investmentReturn,
          50,
          deletedAt: DateTime.now(),
        ),
      ]).call(range: ReportRange.weekly);

      final data = result.tryGetSuccess()!;
      expect(data.totalExpense, 100);
      expect(data.totalIncome, 0);
    });

    test('walletId matches the wallet or the position', () async {
      final transactions = [
        _txn('a', TransactionType.investmentOut, 10, walletId: 'liquid'),
        _txn(
          'b',
          TransactionType.investmentOut,
          20,
          walletId: 'other',
          investmentWalletId: 'liquid',
        ),
        _txn('c', TransactionType.investmentOut, 40, walletId: 'other'),
      ];

      final result = await _investment(
        transactions,
      ).call(range: ReportRange.weekly, walletId: 'liquid');

      expect(result.tryGetSuccess()!.totalExpense, 30);
    });

    test('returns the repository failure', () async {
      final useCase = GetInvestmentTrendUseCase(
        _Transactions(const Error(CcValidationFailure('boom'))),
      );

      final result = await useCase.call(range: ReportRange.weekly);

      expect(result.isError(), isTrue);
    });
  });

  group('GetLiabilityTrendUseCase', () {
    test(
      'borrow and collect are cash in, lend and repay are cash out',
      () async {
        final result = await _liability([
          _txn('1', TransactionType.debtBorrow, 1000),
          _txn('2', TransactionType.debtCollect, 200),
          _txn('3', TransactionType.debtLend, 300),
          _txn('4', TransactionType.debtRepay, 400),
        ]).call(range: ReportRange.weekly);

        final data = result.tryGetSuccess()!;
        expect(data.totalIncome, 1200);
        expect(data.totalExpense, 700);
      },
    );

    test('ignores non-debt types and soft-deleted rows', () async {
      final result = await _liability([
        _txn('1', TransactionType.debtBorrow, 100),
        _txn('2', TransactionType.income, 999),
        _txn('3', TransactionType.debtRepay, 50, deletedAt: DateTime.now()),
      ]).call(range: ReportRange.weekly);

      final data = result.tryGetSuccess()!;
      expect(data.totalIncome, 100);
      expect(data.totalExpense, 0);
    });

    test('filters by wallet and lists newest first', () async {
      final result = await _liability([
        _txn('100_a', TransactionType.debtBorrow, 10, walletId: 'w1'),
        _txn('300_b', TransactionType.debtRepay, 20, walletId: 'w1'),
        _txn('200_c', TransactionType.debtLend, 30, walletId: 'w2'),
      ]).call(range: ReportRange.weekly, walletId: 'w1');

      final data = result.tryGetSuccess()!;
      expect(data.transactions.map((t) => t.id), ['300_b', '100_a']);
    });

    test('returns the repository failure', () async {
      final useCase = GetLiabilityTrendUseCase(
        _Transactions(const Error(CcValidationFailure('boom'))),
      );

      final result = await useCase.call(range: ReportRange.weekly);

      expect(result.isError(), isTrue);
    });
  });
}
