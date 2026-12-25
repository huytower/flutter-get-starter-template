import 'dart:io';

import 'package:app_config/data/datasources/local/box/hive_encryption_migration.dart';
import 'package:app_config/data/datasources/local/box/hive_key_store.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:domain_features/features/wallet/data/models/wallet_hive_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mobile_flutter_template/core/di/hive_registrar.dart';

import '../tool/storage_qa/storage_qa_fixture.dart';

void main() {
  setUpAll(HiveRegistrar.registerAll);

  for (final count in [8, 10000, 50000, 100000]) {
    test(
      'deterministic $count transaction fixture has valid links and sample balances',
      () {
        final fixture = StorageQaFixture(transactionCount: count);
        expect(
          fixture.records.keys,
          containsAll([
            'application',
            'wallet',
            'category',
            'transaction',
            'budget',
            'reconciliation',
            'loan',
          ]),
        );
        final wallets = fixture.records['wallet']!;
        final transactions = fixture.records['transaction']!;
        expect(transactions.length, count);
        final balances = {
          for (final id in ['cash', 'bank'])
            id: (wallets[id] as WalletHiveModel).balance,
        };
        for (final value in transactions.values.cast<TransactionModel>()) {
          expect(wallets.containsKey(value.walletId), isTrue);
          if (value.deletedAt != null || !balances.containsKey(value.walletId))
            continue;
          final direction = switch (value.type) {
            'income' || 'transferIn' => 1,
            'expense' || 'transferOut' => -1,
            _ => 0,
          };
          balances[value.walletId!] =
              balances[value.walletId]! + direction * value.amount!;
        }
        expect(balances, {'cash': 5350000, 'bank': 11500000});
        expect(
          (transactions['transfer-out'] as TransactionModel).transferId,
          (transactions['transfer-in'] as TransactionModel).transferId,
        );
      },
    );
  }

  for (final owner in ['guest', 'account-a']) {
    test(
      'QA oracle preserves $owner, pending fields and post-migration writes',
      () async {
        final directory = await Directory.systemTemp.createTemp('storage_qa_');
        Hive.init(directory.path);
        PrjHiveOpener.resetForTesting();
        final keys = InMemoryHiveKeyStore();
        final fixture = StorageQaFixture(owner: owner);
        try {
          await fixture.seed(directory);
          await expectLater(fixture.seed(directory), throwsStateError);
          await HiveEncryptionMigration.ensureMigrated(
            directory: directory,
            keyStore: keys,
          );
          await fixture.verify();
          await fixture.writeLater();
          await Hive.close();
          await HiveEncryptionMigration.ensureMigrated(
            directory: directory,
            keyStore: keys,
          );
          await fixture.verify(hasLaterWrite: true);
          final box = await PrjHiveOpener.openBox<dynamic>('wallet');
          await box.delete('cash');
          await box.close();
          await expectLater(
            fixture.verify(hasLaterWrite: true),
            throwsStateError,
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
