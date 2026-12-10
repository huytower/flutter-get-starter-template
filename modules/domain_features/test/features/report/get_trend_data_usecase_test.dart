import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/category/domain/repositories/category_repository.dart';
import 'package:domain_features/features/report/domain/report_range.dart';
import 'package:domain_features/features/report/domain/usecases/get_trend_data_usecase.dart';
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

class _Categories implements CategoryRepository {
  _Categories(this.result);
  final Result<List<CategoryEntity>, CcFailure> result;

  @override
  Future<Result<List<CategoryEntity>, CcFailure>> getCategories() async =>
      result;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionEntity _txn(
  String id,
  String type,
  int amount, {
  String walletId = 'w',
  String categoryId = '',
  DateTime? date,
  DateTime? deletedAt,
}) => TransactionEntity(
  id: id,
  type: type,
  amount: amount,
  category: 'x',
  categoryId: categoryId,
  date: date ?? DateTime.now(),
  walletId: walletId,
  deletedAt: deletedAt,
);

GetTrendDataUseCase _build(
  List<TransactionEntity> transactions, {
  Result<List<CategoryEntity>, CcFailure> categories = const Success([]),
}) => GetTrendDataUseCase(
  _Transactions(Success(transactions)),
  _Categories(categories),
);

void main() {
  group('GetTrendDataUseCase', () {
    test('totals only real income and expense', () async {
      final result = await _build([
        _txn('i', TransactionType.income, 500),
        _txn('e', TransactionType.expense, 200),
        _txn('t', TransactionType.transferOut, 999),
        _txn('b', TransactionType.debtBorrow, 777),
        _txn('inv', TransactionType.investmentOut, 666),
        _txn('d', TransactionType.expense, 300, deletedAt: DateTime.now()),
      ]).call(range: ReportRange.weekly);

      final trend = result.tryGetSuccess()!;
      expect(trend.totalIncome, 500);
      expect(trend.totalExpense, 200);
      expect(trend.transactions.map((t) => t.id).toSet(), {'i', 'e'});
    });

    test('a wallet filter keeps only that wallet', () async {
      final result = await _build([
        _txn('a', TransactionType.expense, 100, walletId: 'cash'),
        _txn('b', TransactionType.expense, 400, walletId: 'bank'),
      ]).call(range: ReportRange.weekly, walletId: 'cash');

      final trend = result.tryGetSuccess()!;
      expect(trend.totalExpense, 100);
      expect(trend.transactions.single.id, 'a');
    });

    test('weekly gives four points, monthly three, yearly twelve', () async {
      final useCase = _build([_txn('e', TransactionType.expense, 100)]);

      final weekly = await useCase.call(range: ReportRange.weekly);
      final monthly = await useCase.call(range: ReportRange.monthly);
      final yearly = await useCase.call(range: ReportRange.yearly);

      expect(weekly.tryGetSuccess()!.points, hasLength(4));
      expect(monthly.tryGetSuccess()!.points, hasLength(3));
      expect(yearly.tryGetSuccess()!.points, hasLength(12));
    });

    test('point amounts add up to the totals', () async {
      final result = await _build([
        _txn('i', TransactionType.income, 500),
        _txn('e', TransactionType.expense, 200),
      ]).call(range: ReportRange.weekly);

      final trend = result.tryGetSuccess()!;
      expect(trend.points.fold<double>(0, (s, p) => s + p.income), 500);
      expect(trend.points.fold<double>(0, (s, p) => s + p.expense), 200);
    });

    test('transactions come newest first by their creation id', () async {
      final result = await _build([
        _txn('100_out', TransactionType.expense, 1),
        _txn('300', TransactionType.expense, 1),
        _txn('200', TransactionType.expense, 1),
      ]).call(range: ReportRange.weekly);

      expect(result.tryGetSuccess()!.transactions.map((t) => t.id), [
        '300',
        '200',
        '100_out',
      ]);
    });

    test('the category icon is copied onto each transaction', () async {
      final result = await _build(
        [_txn('e', TransactionType.expense, 1, categoryId: 'food')],
        categories: const Success([
          CategoryEntity(
            id: 'food',
            nameKey: 'food',
            iconCode: 42,
            groupId: 'g',
          ),
        ]),
      ).call(range: ReportRange.weekly);

      expect(result.tryGetSuccess()!.transactions.single.categoryIconCode, 42);
    });

    test('a failing category read does not fail the report', () async {
      final result = await _build(
        [_txn('e', TransactionType.expense, 100)],
        categories: const Error(CcServerFailure('boom')),
      ).call(range: ReportRange.weekly);

      expect(result.isSuccess(), isTrue);
      expect(result.tryGetSuccess()!.totalExpense, 100);
    });

    test('a failing transaction read is returned', () async {
      const failure = CcServerFailure('boom');

      final result = await GetTrendDataUseCase(
        _Transactions(const Error(failure)),
        _Categories(const Success([])),
      ).call(range: ReportRange.weekly);

      expect(result.tryGetError(), failure);
    });
  });
}
