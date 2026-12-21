import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/exchange_rates/conversion_use.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart';
import 'package:domain_features/features/reconciliation/domain/entities/reconciliation_entity.dart';
import 'package:domain_features/features/reconciliation/domain/repositories/reconciliation_repository.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/transaction/domain/services/reconciled_period_lock.dart';
import 'package:domain_features/features/transaction/domain/services/transaction_legs.dart';
import 'package:domain_features/features/transaction/domain/usecases/create_wallet_transfer_usecase.dart';
import 'package:domain_features/features/transaction/domain/usecases/delete_transaction_usecase.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_ledger.dart';
import 'package:domain_features/features/wallet/domain/usecases/get_wallet_book_balance_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _Wallets implements WalletRepository {
  @override
  Future<Result<WalletEntity, CcFailure>> getWallet(String id) async => Success(
    WalletEntity(
      id: id,
      name: id,
      balance: 100000,
      iconCode: 0,
      type: WalletType.bank,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      currencyCode: id,
    ),
  );
  @override
  Future<Result<void, CcFailure>> updateWallet(WalletEntity wallet) async =>
      const Success(null);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Recording extends _Transactions {
  @override
  Future<Result<List<TransactionEntity>, CcFailure>> getTransactionsByWallet(
    String id,
  ) async => const Success([]);
  final writes = <TransactionEntity>[];
  @override
  Future<Result<void, CcFailure>> createTransaction(
    TransactionEntity item,
  ) async {
    writes.add(item);
    return const Success(null);
  }
}

class _FailedConversion extends CurrencyConversionService {
  _FailedConversion() : super(_NoRates());
  @override
  Future<Result<int, CcFailure>> convertAmount({
    required num amount,
    required String fromCurrency,
    required String toCurrency,
    DateTime? date,
    ConversionUse use = ConversionUse.display,
  }) async => const Error(CcCacheFailure('rate unavailable'));
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Reconciliations implements ReconciliationRepository {
  _Reconciliations(this.latestDate);

  final DateTime? latestDate;

  @override
  Future<Result<ReconciliationEntity?, CcFailure>> getLatest() async => Success(
    latestDate == null
        ? null
        : ReconciliationEntity(
            id: 'r1',
            year: 2026,
            week: 48,
            systemTotal: 0,
            actualTotal: 0,
            difference: 0,
            allocations: const [],
            adjustmentTransactionIds: const [],
            date: latestDate!,
          ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  _Transactions();
  final List<TransactionEntity> all = const [];

  final List<String> deleted = [];

  @override
  Future<Result<List<TransactionEntity>, CcFailure>>
  getListTransactions() async => Success(all);

  @override
  Future<Result<void, CcFailure>> softDeleteByIds(List<String> ids) async {
    deleted.addAll(ids);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionEntity _tx(DateTime date) => TransactionEntity(
  id: 't1',
  type: TransactionType.expense,
  amount: 50000,
  category: 'Food',
  date: date,
  walletId: 'cash',
);

class _ReadError extends _Reconciliations {
  _ReadError() : super(null);
  @override
  Future<Result<ReconciliationEntity?, CcFailure>> getLatest() async =>
      const Error(CcCacheFailure('unavailable'));
}

class _ListError extends _Transactions {
  @override
  Future<Result<List<TransactionEntity>, CcFailure>>
  getListTransactions() async => const Error(CcCacheFailure('unavailable'));
}

class _NoRates implements ExchangeRateRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final currency = CurrencyConversionService(_NoRates());
  final unlocked = ReconciledPeriodLock(_Reconciliations(null));
  test('regression: read failure prevents deleting a transaction', () async {
    final repo = _Transactions();
    final result = await DeleteTransactionUseCase(
      repo,
      TransactionLegs(repo, currency, ReconciledPeriodLock(_ReadError())),
    )(_tx(DateTime.now()));
    expect(result.isSuccess(), false);
    expect(repo.deleted, isEmpty);
  });
  test(
    'regression: wallet cleanup refuses a failed transaction read',
    () async {
      expect(
        (await WalletLedger(
          _ListError(),
          currency,
          unlocked,
        ).removeTransactionsOf('cash')).isSuccess(),
        false,
      );
    },
  );
  test('regression: rate failure writes neither transfer leg', () async {
    final repo = _Recording();
    final wallets = _Wallets();
    final rates = _FailedConversion();
    final base = CurrencyConstants.currentPrimaryCurrency;
    final target = base == 'USD' ? 'VND' : 'USD';
    final result =
        await CreateWalletTransferUseCase(
          repo,
          wallets,
          GetWalletBookBalanceUseCase(wallets, repo, rates),
          rates,
        )(
          CreateWalletTransferParams(
            sourceWalletId: base,
            destinationWalletId: target,
            amount: 100,
            date: DateTime.now(),
            categoryLabel: 'transfer',
          ),
        );
    expect(result.isSuccess(), false);
    expect(repo.writes, isEmpty);
  });
}
