import 'dart:io';
import 'dart:typed_data';

import 'package:app_config/data/datasources/local/box/hive_encryption_migration.dart';
import 'package:app_config/data/datasources/local/box/hive_record_codec.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:domain_features/features/transaction/data/models/transaction_model.dart';
import 'package:hive_ce/hive_ce.dart';

import 'storage_qa_records.dart';

/// Deterministic synthetic adapter data. Never reads or exports user records.
class StorageQaFixture {
  StorageQaFixture({this.owner = 'guest', this.transactionCount = 8}) {
    if (transactionCount < 8 || transactionCount.isOdd) {
      throw ArgumentError('Use an even transaction count of at least eight');
    }
    records = storageQaRecords(owner);
    final transactions = records['transaction']!;
    for (var index = transactions.length; index < transactionCount; index++) {
      final id = 'synthetic-$index';
      transactions[id] = TransactionModel(
        id: id,
        type: index.isEven ? 'income' : 'expense',
        amount: 1,
        walletId: 'cash',
        categoryId: 'food',
        date: DateTime.utc(2026, 12, 21).toIso8601String(),
        currencyCode: 'VND',
        syncStatus: 'pending',
      );
    }
    snapshots = {
      for (final box in records.entries)
        box.key: {
          for (final record in box.value.entries)
            record.key: HiveRecordCodec.encode(record.value),
        },
    };
  }

  final String owner;
  final int transactionCount;
  late final Map<String, Map<String, Object>> records;
  late final Map<String, Map<String, Uint8List>> snapshots;

  /// Refuses all existing Hive data, including interrupted QA seeding.
  Future<void> seed(Directory directory) async {
    if (directory.listSync().whereType<File>().any(
      (file) =>
          file.path.contains('.hive') ||
          file.path.endsWith('.plain.bak') ||
          file.path.contains(HiveEncryptionMigration.stateFileName),
    )) {
      throw StateError('Seed refused: this directory already contains storage');
    }
    for (final entry in records.entries) {
      final box = await Hive.openBox<dynamic>(entry.key, crashRecovery: false);
      try {
        await box.putAll(entry.value);
        await box.flush();
      } finally {
        await box.close();
      }
    }
  }

  /// Compares keys and every adapter field, not only record counts.
  Future<void> verify({bool hasLaterWrite = false}) async {
    for (final entry in snapshots.entries) {
      final box = await PrjHiveOpener.openBox<dynamic>(entry.key);
      try {
        final expectedLength =
            entry.value.length +
            (entry.key == 'transaction' && hasLaterWrite ? 1 : 0);
        if (box.length != expectedLength) {
          throw StateError('Oracle record count mismatch: ${entry.key}');
        }
        for (final record in entry.value.entries) {
          if (!box.containsKey(record.key) ||
              !HiveRecordCodec.matches(record.value, box.get(record.key))) {
            throw StateError(
              'Oracle adapter mismatch: ${entry.key}/${record.key}',
            );
          }
        }
        if (entry.key == 'transaction' &&
            hasLaterWrite &&
            !HiveRecordCodec.matches(
              HiveRecordCodec.encode(_later()),
              box.get('qa-later'),
            )) {
          throw StateError('Post-migration write did not survive restart');
        }
      } finally {
        await box.close();
      }
    }
  }

  Future<void> writeLater() async {
    final box = await PrjHiveOpener.openBox<dynamic>('transaction');
    try {
      await box.put('qa-later', _later());
      await box.flush();
    } finally {
      await box.close();
    }
  }

  TransactionModel _later() => TransactionModel(
    id: 'qa-later',
    type: 'expense',
    amount: 9,
    walletId: 'cash',
    categoryId: 'food',
    date: DateTime.utc(2026, 12, 22).toIso8601String(),
    currencyCode: 'VND',
    syncStatus: 'pending',
  );
}
