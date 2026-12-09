import 'package:cc_sdk_data/export_cc_sdk_data.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/exchange_rates/currency_conversion_service.dart';
import 'package:domain_features/core/exchange_rates/exchange_rate_repository.dart';
import 'package:domain_features/features/transaction/domain/repositories/transaction_repository.dart';
import 'package:domain_features/features/wallet/domain/entities/wallet_delete_outcome.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_deletion_rule.dart';
import 'package:domain_features/features/wallet/domain/services/wallet_ledger.dart';
import 'package:domain_features/features/wallet/domain/usecases/delete_wallet_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../support/no_reconciliations.dart';

WalletEntity _wallet(String id, String type) => WalletEntity(
  id: id,
  name: id,
  balance: 0,
  iconCode: 0,
  type: type,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _Wallets implements WalletRepository {
  final Map<String, WalletEntity> store = {};

  @override
  Future<Result<WalletEntity, CcFailure>> getWallet(String id) async {
    final wallet = store[id];
    return wallet == null
        ? const Error(CcValidationFailure('not found'))
        : Success(wallet);
  }

  @override
  Future<Result<void, CcFailure>> deleteWallet(String id) async {
    store.remove(id);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  final List<TransactionEntity> all = [];
  final List<String> softDeleted = [];

  @override
  Future<Result<List<TransactionEntity>, CcFailure>>
  getListTransactions() async => Success(List.of(all));

  @override
  Future<Result<void, CcFailure>> softDeleteByIds(List<String> ids) async {
    softDeleted.addAll(ids);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoRates implements ExchangeRateRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionEntity _txn(String wallet) => TransactionEntity(
  id: 't-$wallet',
  type: TransactionType.expense,
  amount: 10,
  category: 'Food',
  date: DateTime.now(),
  walletId: wallet,
);

void main() {
  late _Wallets wallets;
  late _Transactions transactions;
  late DeleteWalletUseCase useCase;

  setUp(() {
    wallets = _Wallets();
    transactions = _Transactions();
    useCase = DeleteWalletUseCase(
      wallets,
      WalletLedger(
        transactions,
        CurrencyConversionService(_NoRates()),
        noReconciliationLock(),
      ),
    );
  });

  test('Cash and the default bank are protected', () async {
    wallets.store['cash'] = _wallet('cash', WalletType.cash);
    wallets.store[WalletDeletionRule.defaultBankId] = _wallet(
      WalletDeletionRule.defaultBankId,
      WalletType.bank,
    );

    expect(
      (await useCase('cash')).tryGetSuccess(),
      WalletDeleteOutcome.protected,
    );
    expect(
      (await useCase(WalletDeletionRule.defaultBankId)).tryGetSuccess(),
      WalletDeleteOutcome.protected,
    );
    expect(wallets.store, hasLength(2));
  });

  test('a liquid wallet with transactions is not empty, so it stays', () async {
    wallets.store['bank2'] = _wallet('bank2', WalletType.bank);
    transactions.all.add(_txn('bank2'));

    expect(
      (await useCase('bank2')).tryGetSuccess(),
      WalletDeleteOutcome.notEmpty,
    );
    expect(wallets.store.containsKey('bank2'), isTrue);
    expect(transactions.softDeleted, isEmpty);
  });

  test('an empty liquid wallet is deleted', () async {
    wallets.store['bank2'] = _wallet('bank2', WalletType.bank);

    expect(
      (await useCase('bank2')).tryGetSuccess(),
      WalletDeleteOutcome.success,
    );
    expect(wallets.store, isEmpty);
  });

  test(
    'an investment position is deleted with its open transactions',
    () async {
      wallets.store['gold'] = _wallet('gold', WalletType.investment);
      transactions.all.add(_txn('gold'));

      expect(
        (await useCase('gold')).tryGetSuccess(),
        WalletDeleteOutcome.success,
      );
      expect(transactions.softDeleted, ['t-gold']);
      expect(wallets.store, isEmpty);
    },
  );

  test('an unknown wallet is an error, not a silent success', () async {
    expect((await useCase('missing')).isError(), isTrue);
  });
}
