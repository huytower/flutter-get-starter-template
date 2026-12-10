import 'dart:io';

import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/core/data/sync/remote_changes.dart';
import 'package:domain_features/features/firestore/enum/sync_status.dart';
import 'package:domain_features/features/firestore/remote_deletion_applier.dart';
import 'package:domain_features/features/wallet/data/models/wallet_hive_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

class _Cloud implements FirestoreSyncService {
  final List<Map<String, dynamic>> tombstones = [];
  int commits = 0;

  @override
  Future<RemoteChanges> fetchDeletions(String userId) async =>
      RemoteChanges(docs: tombstones, commit: () async => commits++);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _deletedAt = DateTime(2026, 6, 1);

Map<String, dynamic> _tombstone(String collection, String id) => {
  'collection': collection,
  'documentId': id,
  'deletedAt': _deletedAt.toIso8601String(),
};

WalletHiveModel _wallet(
  String id, {
  SyncStatus status = SyncStatus.synced,
  DateTime? modifiedAt,
}) => WalletHiveModel(
  id: id,
  name: 'Wallet $id',
  balance: 0,
  iconCode: 0,
  type: 'liquid',
  createdAt: DateTime(2026),
  syncStatus: status.name,
  lastModifiedAt: modifiedAt ?? DateTime(2026, 5),
);

void main() {
  late Directory dir;
  late Box<WalletHiveModel> box;
  late _Cloud cloud;
  late RemoteDeletionApplier applier;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('remote_deletions');
    Hive.init(dir.path);
    Hive.registerAdapter(WalletHiveModelAdapter());
    box = await Hive.openBox<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
  });

  setUp(() async {
    await box.clear();
    cloud = _Cloud();
    applier = RemoteDeletionApplier(cloud);
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('a record deleted on another device is removed here', () async {
    await box.put('w1', _wallet('w1'));
    await box.put('w2', _wallet('w2'));
    cloud.tombstones.add(_tombstone('wallets', 'w1'));

    final hasRemoved = await applier.apply('uid');

    expect(hasRemoved, isTrue);
    expect(box.keys, ['w2']);
  });

  test(
    'a tombstone for a record this device never had changes nothing',
    () async {
      await box.put('w2', _wallet('w2'));
      cloud.tombstones.add(_tombstone('wallets', 'w1'));

      expect(await applier.apply('uid'), isFalse);
      expect(box.keys, ['w2']);
    },
  );

  test('changes still waiting to upload are kept', () async {
    await box.put('w1', _wallet('w1', status: SyncStatus.pending));
    cloud.tombstones.add(_tombstone('wallets', 'w1'));

    expect(await applier.apply('uid'), isFalse);
    expect(box.keys, ['w1']);
  });

  test('a record edited after the delete is kept', () async {
    await box.put('w1', _wallet('w1', modifiedAt: DateTime(2026, 7)));
    cloud.tombstones.add(_tombstone('wallets', 'w1'));

    expect(await applier.apply('uid'), isFalse);
    expect(box.keys, ['w1']);
  });

  test('an unknown collection or a malformed tombstone is ignored', () async {
    await box.put('w1', _wallet('w1'));
    cloud.tombstones
      ..add(_tombstone('transactions', 'w1'))
      ..add({'collection': 'wallets'});

    expect(await applier.apply('uid'), isFalse);
    expect(box.keys, ['w1']);
  });
}
