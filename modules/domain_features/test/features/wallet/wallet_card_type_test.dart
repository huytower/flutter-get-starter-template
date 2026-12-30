import 'dart:io';

import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/firestore/enum/sync_status.dart';
import 'package:domain_features/features/firestore/models/sync_metadata.dart';
import 'package:domain_features/features/wallet/data/models/wallet_hive_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

void main() {
  final date = DateTime(2026, 12, 19);
  final bank = WalletEntity(
    id: 'bank',
    name: 'Bank',
    balance: 100,
    iconCode: 0,
    type: WalletType.bank,
    createdAt: date,
    updatedAt: date,
    cardType: WalletCardType.credit,
  );

  test('card type survives entity copies, sync metadata and Firestore', () {
    final model = WalletHiveModel.fromEntity(bank.copyWith(name: 'Renamed'));
    expect(model.toEntity().cardType, WalletCardType.credit);
    final synced = model.copyWithSyncMetadata(
      SyncMetadata(localId: bank.id, status: SyncStatus.synced),
    );
    expect(synced.cardType, 'credit');
    final restored = WalletHiveModel.fromFirestoreData(
      synced.toFirestoreData(),
      bank.id,
    );
    expect(restored.toEntity().cardType, WalletCardType.credit);
    expect(restored.balance, 100);
  });

  test('None survives copies and Firestore round-trip', () {
    final cleared = bank.copyWith(cardType: WalletCardType.none);
    final model = WalletHiveModel.fromEntity(cleared.copyWith(name: 'No card'));
    expect(model.toEntity().cardType, WalletCardType.none);
    final restored = WalletHiveModel.fromFirestoreData(
      model.toFirestoreData(),
      bank.id,
    );
    expect(restored.toEntity().cardType, WalletCardType.none);
  });

  test('legacy local and cloud wallets default to Debit', () {
    final fields = <Object?>[
      13,
      0,
      'bank',
      1,
      '',
      2,
      100,
      3,
      0,
      4,
      WalletType.bank,
      5,
      date,
      6,
      null,
      7,
      null,
      8,
      null,
      9,
      null,
      10,
      null,
      11,
      0,
      12,
      'USD',
    ];
    final legacy = WalletHiveModelAdapter().read(_LegacyReader(fields));
    expect(legacy.toEntity().cardType, WalletCardType.debit);
    final cloud = WalletHiveModel.fromEntity(bank).toFirestoreData()
      ..remove('cardType');
    expect(
      WalletHiveModel.fromFirestoreData(cloud, bank.id).toEntity().cardType,
      WalletCardType.debit,
    );
    cloud['cardType'] = 'unknown';
    expect(
      WalletHiveModel.fromFirestoreData(cloud, bank.id).toEntity().cardType,
      WalletCardType.debit,
    );
  });

  test('Hive persists Credit after closing and reopening the box', () async {
    final directory = await Directory.systemTemp.createTemp(
      'wallet-card-type-',
    );
    Hive.init(directory.path);
    Hive.registerAdapter(WalletHiveModelAdapter());
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    var box = await Hive.openBox<WalletHiveModel>('wallets');
    await box.put(bank.id, WalletHiveModel.fromEntity(bank));
    await box.put(
      'none',
      WalletHiveModel.fromEntity(bank.copyWith(cardType: WalletCardType.none)),
    );
    await box.close();
    box = await Hive.openBox<WalletHiveModel>('wallets');
    expect(box.get(bank.id)!.toEntity().cardType, WalletCardType.credit);
    expect(box.get(bank.id)!.balance, 100);
    expect(box.get('none')!.toEntity().cardType, WalletCardType.none);
  });
}

class _LegacyReader implements BinaryReader {
  _LegacyReader(this.values);
  final List<Object?> values;
  int index = 0;
  @override
  int readByte() => values[index++] as int;
  @override
  dynamic read([int? typeId]) => values[index++];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
