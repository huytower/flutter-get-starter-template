import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/hive_encryption_migration.dart';
import 'package:app_config/data/datasources/local/box/hive_key_store.dart';
import 'package:app_config/data/datasources/local/box/hive_record_codec.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:domain_features/features/budget_limit/data/models/budget_limit_model.dart';
import 'package:domain_features/features/category/data/models/category_model.dart';
import 'package:domain_features/features/liability/data/models/liability_installment_model.dart';
import 'package:domain_features/features/liability/data/models/liability_model.dart';
import 'package:domain_features/features/reconciliation/data/models/reconciliation_allocation_model.dart';
import 'package:domain_features/features/reconciliation/data/models/reconciliation_model.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:domain_features/features/wallet/data/models/wallet_hive_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mobile_flutter_template/core/di/hive_registrar.dart';

void main() {
  setUpAll(HiveRegistrar.registerAll);
  for (final owner in ['guest', 'account-a']) {
    test(
      'upgrade preserves all seven real boxes for $owner and later writes',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'real_hive_upgrade_',
        );
        Hive.init(directory.path);
        PrjHiveOpener.resetForTesting();
        try {
          final fixtures = _fixtures(owner);
          final snapshots = {
            for (final box in fixtures.entries)
              box.key: {
                for (final record in box.value.entries)
                  record.key: HiveRecordCodec.encode(record.value),
              },
          };
          for (final entry in fixtures.entries) {
            final box = await Hive.openBox<dynamic>(entry.key);
            await box.putAll(entry.value);
            await box.close();
          }
          final keys = InMemoryHiveKeyStore();
          Future<void> migrate() => HiveEncryptionMigration.ensureMigrated(
            directory: directory,
            keyStore: keys,
          );
          await migrate();
          for (final entry in snapshots.entries) {
            final box = await PrjHiveOpener.openBox<dynamic>(entry.key);
            expect(box.length, entry.value.length);
            for (final record in entry.value.entries) {
              expect(
                HiveRecordCodec.matches(record.value, box.get(record.key)),
                isTrue,
                reason: '${entry.key}/${record.key}',
              );
            }
          }
          final application =
              Hive.box<dynamic>('application').get('settings') as PrjAppStorage;
          final wallet =
              Hive.box<dynamic>('wallet').get('cash') as WalletHiveModel;
          expect(application.financialDataOwnerId, owner);
          expect(application.pendingCloudDeletes, ['transactions/removed']);
          expect(wallet.balance, 123456);
          expect(wallet.syncStatus, 'pending');
          expect(wallet.box, same(Hive.box<dynamic>('wallet')));
          final transactions = Hive.box<dynamic>('transaction');
          expect(
            (transactions.get('out') as TransactionModel).transferId,
            (transactions.get('in') as TransactionModel).transferId,
          );
          expect(
            (transactions.get('deleted') as TransactionModel).deletedAt,
            '2026-12-20T00:00:00.000Z',
          );
          await transactions.put(
            'later',
            TransactionModel(
              id: 'later',
              amount: 9,
              walletId: 'cash',
              syncStatus: 'pending',
            ),
          );
          await Hive.close();
          await migrate();
          expect(
            (await PrjHiveOpener.openBox<dynamic>(
              'transaction',
            )).get('later').amount,
            9,
          );
          expect(
            directory.listSync().whereType<File>().any(
              (file) =>
                  file.path.endsWith('.plain.bak') ||
                  file.path.contains('__enc_tmp.hive'),
            ),
            isFalse,
          );
        } finally {
          await Hive.close();
          PrjHiveOpener.resetForTesting();
          await directory.delete(recursive: true);
        }
      },
    );
  }
}

Map<String, Map<String, Object>> _fixtures(String owner) {
  final date = DateTime.utc(2026, 12, 20);
  return {
    'application': {
      'settings': PrjAppStorage(
        financialDataOwnerId: owner,
        currencyCode: 'JPY',
        pendingCloudDeletes: ['transactions/removed'],
        accountSettingsSyncedJson: '{"currencyCode":"JPY"}',
        completedGuidelineTaskIds: ['first_expense'],
      ),
    },
    'wallet': {
      'cash': WalletHiveModel(
        id: 'cash',
        name: 'Cash',
        balance: 123456,
        iconCode: 1,
        type: 'cash',
        createdAt: date,
        currencyCode: 'JPY',
        syncStatus: 'pending',
        remoteId: 'remote-cash',
        lastModifiedAt: date,
        lastSyncedAt: date,
      ),
    },
    'category': {
      'food': CategoryModel(
        id: 'food',
        nameKey: 'food',
        iconCode: 1,
        groupId: 'living',
        hasEnabled: false,
        syncStatus: 'pending',
        lastModifiedAt: date,
      ),
    },
    'transaction': {
      for (final leg in ['out', 'in'])
        leg: TransactionModel(
          id: leg,
          type: leg == 'out' ? 'investmentOut' : 'investmentIn',
          amount: 250,
          walletId: leg == 'out' ? 'cash' : 'position',
          investmentWalletId: 'position',
          transferId: 'pair',
          date: date.toIso8601String(),
          currencyCode: 'JPY',
          syncStatus: 'pending',
          lastModifiedAt: date,
          categoryId: 'food',
          note: 'fixture',
          lat: 10,
          lng: 20,
        ),
      'deleted': TransactionModel(
        id: 'deleted',
        type: 'expense',
        amount: 25,
        walletId: 'cash',
        deletedAt: date.toIso8601String(),
        syncStatus: 'pending',
      ),
    },
    'budget': {
      'food': BudgetLimitModel(
        id: 'food',
        categoryId: 'food',
        name: 'Food',
        limit: 500,
        order: 2,
        hasClosed: false,
        hasFixedPrice: true,
        currencyCode: 'JPY',
        syncStatus: 'pending',
        lastModifiedAt: date,
      ),
    },
    'reconciliation': {
      'audit': ReconciliationModel(
        id: 'audit',
        year: 2026,
        week: 51,
        systemTotal: 100,
        actualTotal: 90,
        difference: -10,
        date: date.toIso8601String(),
        adjustmentTransactionIds: ['adjustment'],
        allocations: [
          ReconciliationAllocationModel(
            walletId: 'cash',
            walletName: 'Cash',
            bookBalance: 100,
            actualBalance: 90,
          ),
        ],
        currencyCode: 'JPY',
        syncStatus: 'pending',
      ),
    },
    'loan': {
      'borrow': LiabilityModel(
        id: 'borrow',
        direction: 'borrow',
        principalAmount: 300,
        categoryId: 'food',
        categoryLabel: 'Food',
        walletId: 'cash',
        repaymentMethod: 'installment',
        createdAt: date.toIso8601String(),
        installments: [
          LiabilityInstallmentModel(
            dueDate: date.toIso8601String(),
            amount: 30,
          ),
        ],
        currencyCode: 'JPY',
        syncStatus: 'pending',
        lastModifiedAt: date,
      ),
    },
  };
}
