import 'dart:convert';
import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:domain_features/features/budget_limit/data/models/budget_limit_model.dart';
import 'package:domain_features/features/category/data/models/category_model.dart';
import 'package:domain_features/features/firestore/financial_command_cache.dart';
import 'package:domain_features/features/firestore/financial_command_capture.dart';
import 'package:domain_features/features/firestore/financial_command_projection.dart';
import 'package:domain_features/features/liability/data/models/liability_model.dart';
import 'package:domain_features/features/reconciliation/data/models/reconciliation_allocation_model.dart';
import 'package:domain_features/features/reconciliation/data/models/reconciliation_model.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:domain_features/features/wallet/data/models/wallet_hive_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

void main() {
  late Directory directory;
  late Box<TransactionModel> transactions;
  late PrjAppStorage storage;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('command-projection-');
    Hive.init(directory.path);
    if (!Hive.isAdapterRegistered(PrjAppStorageAdapter().typeId)) {
      Hive.registerAdapter(PrjAppStorageAdapter());
    }
    if (!Hive.isAdapterRegistered(TransactionModelAdapter().typeId)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(WalletHiveModelAdapter().typeId)) {
      Hive.registerAdapter(WalletHiveModelAdapter());
    }
    if (!Hive.isAdapterRegistered(ReconciliationModelAdapter().typeId)) {
      Hive.registerAdapter(ReconciliationModelAdapter());
    }
    if (!Hive.isAdapterRegistered(
      ReconciliationAllocationModelAdapter().typeId,
    )) {
      Hive.registerAdapter(ReconciliationAllocationModelAdapter());
    }
    final application = await Hive.openBox<PrjAppStorage>(
      PrjHiveBox.APP_BOX_NAME,
    );
    storage = PrjAppStorage(financialDataOwnerId: 'A', currencyCode: 'VND');
    await application.put(PrjHiveBox.keyDefault, storage);
    PrjAppStorage.instance = storage;
    transactions = await Hive.openBox<TransactionModel>(
      PrjHiveBox.TRANSACTION_BOX_NAME,
    );
    await Hive.openBox<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
    await Hive.openBox<LiabilityModel>(PrjHiveBox.LIABILITY_BOX_NAME);
    await Hive.openBox<ReconciliationModel>(PrjHiveBox.RECONCILIATION_BOX_NAME);
    await Hive.openBox<BudgetLimitModel>(PrjHiveBox.BUDGET_BOX_NAME);
    await Hive.openBox<CategoryModel>(PrjHiveBox.CATEGORY_BOX_NAME);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  TransactionModel local(int amount, {String status = 'pending'}) =>
      TransactionModel(
        id: 'coffee',
        type: 'expense',
        amount: amount,
        date: '2026-11-25T11:00:00Z',
        walletId: 'cash',
        currencyCode: 'VND',
        syncStatus: status,
        note: 'Keep original note',
      );
  Map<String, dynamic> snapshot() => {
    'state': {
      'revision': 4,
      'currencyCode': 'VND',
      'auditDay': 6,
      'hasEverReconciled': true,
    },
    'wallets': <String, dynamic>{},
    'transactions': {
      'coffee': {
        ...local(50000).toFirestoreData(),
        'localId': 'coffee',
        'remoteId': 'coffee',
        'lastModifiedAt': '2026-11-25T12:00:00Z',
      },
    },
    'loans': <String, dynamic>{},
    'reconciliations': <String, dynamic>{},
    'budgets': <String, dynamic>{},
    'categories': <String, dynamic>{},
    'profile': {
      'settings': {'currencyCode': 'VND', 'weeklyAuditDayIndex': 6},
    },
  };

  test(
    'rejected proposal restores actual Hive data and keeps its submitted content',
    () async {
      final submitted = local(500000);
      await transactions.put('coffee', submitted);
      final proposal = {'transactions/coffee': submitted.toFirestoreData()};
      await FinancialCommandProjection().apply(
        snapshot(),
        proposal,
        () => true,
      );
      expect(transactions.get('coffee')!.amount, 50000);
      expect(transactions.get('coffee')!.syncStatus, 'synced');
      expect((proposal['transactions/coffee'] as Map)['amount'], 500000);
      expect(transactions.get('coffee')!.note, 'Keep original note');
    },
  );
  test(
    'a newer local edit is not overwritten by an older command response',
    () async {
      final submitted = local(500000);
      await transactions.put('coffee', local(600000));
      await FinancialCommandProjection().apply(snapshot(), {
        'transactions/coffee': submitted.toFirestoreData(),
      }, () => true);
      expect(transactions.get('coffee')!.amount, 600000);
      expect(transactions.get('coffee')!.syncStatus, 'pending');
    },
  );
  test('ended session cannot apply records or account settings', () async {
    await transactions.put('coffee', local(500000));
    storage.currencyCode = 'USD';
    await FinancialCommandProjection().apply(snapshot(), {}, () => false);
    expect(transactions.get('coffee')!.amount, 500000);
    expect(storage.currencyCode, 'USD');
  });
  test(
    'capture preserves explicit counts and never infers untouched wallet amounts',
    () async {
      storage.confirmedFinancialLedgerJson = jsonEncode(snapshot());
      final box = Hive.box<ReconciliationModel>(
        PrjHiveBox.RECONCILIATION_BOX_NAME,
      );
      await box.put(
        'close',
        ReconciliationModel(
          id: 'close',
          year: 2026,
          week: 48,
          systemTotal: 950000,
          actualTotal: 950000,
          difference: 0,
          date: '2026-11-25T12:00:00Z',
          adjustmentTransactionIds: [],
          allocations: [
            ReconciliationAllocationModel(
              walletId: 'cash',
              walletName: 'Cash',
              bookBalance: 950000,
              actualBalance: 950000,
            ),
          ],
          currencyCode: 'VND',
          syncStatus: 'pending',
          countedActualByWalletId: {},
        ),
      );
      await box.close();
      final reopened = await Hive.openBox<ReconciliationModel>(
        PrjHiveBox.RECONCILIATION_BOX_NAME,
      );
      final record = reopened.get('close')!;
      expect(record.countedActualByWalletId, isEmpty);
      final captured = FinancialCommandCapture(
        FinancialCommandCache(),
      ).next('A')!;
      expect(captured.operation['kind'], 'reconcile');
      expect(captured.operation['actualByWalletId'], isEmpty);
    },
  );

  test(
    'initial wallet acknowledgement ignores volatile upload timestamps',
    () async {
      final box = Hive.box<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
      final wallet = WalletHiveModel(
        id: 'wallet_cash',
        name: '',
        balance: 0,
        iconCode: 1,
        type: 'cash',
        createdAt: DateTime.utc(2026, 11, 25),
        currencyCode: 'VND',
      );
      await box.put(wallet.id, wallet);
      final proposal = {'wallets/wallet_cash': wallet.toFirestoreData()};
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final remote = snapshot()
        ..['wallets'] = {
          'wallet_cash': {
            ...wallet.toFirestoreData(),
            'localId': 'wallet_cash',
            'remoteId': 'wallet_cash',
            'lastModifiedAt': '2026-11-25T12:00:00Z',
          },
        };
      await FinancialCommandProjection().apply(remote, proposal, () => true);
      expect(box.get(wallet.id)!.syncMetadata.status.name, 'synced');
    },
  );

  test('confirmed server deletes remove stale local records', () async {
    await transactions.put('coffee', local(50000, status: 'synced'));
    final empty = snapshot()..['transactions'] = <String, dynamic>{};
    await FinancialCommandProjection().apply(empty, {}, () => true);
    expect(transactions.get('coffee'), isNull);
  });
}
