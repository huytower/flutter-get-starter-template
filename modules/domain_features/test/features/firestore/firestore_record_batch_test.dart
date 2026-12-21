import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/core/data/sync/versioned_sync_record.dart';
import 'package:flutter_test/flutter_test.dart';

// Test double for the third-party Firestore boundary.
// ignore: subtype_of_sealed_class
class _Reference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Reference(this.id);
  @override
  final String id;
}

// Test double for the third-party Firestore boundary.
// ignore: subtype_of_sealed_class
class _Collection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Reference(path!);
}

// Test double for the third-party Firestore boundary.
// ignore: subtype_of_sealed_class
class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this.value);
  final Map<String, dynamic>? value;
  @override
  bool get exists => value != null;
  @override
  Map<String, dynamic>? data() => value;
}

class _Transaction extends Fake implements Transaction {
  _Transaction(this.store);
  final _Store store;
  final changes = <String, Map<String, dynamic>>{};

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> reference,
  ) async {
    store.onRead?.call();
    return _Snapshot(store.documents[reference.id]) as DocumentSnapshot<T>;
  }

  @override
  Transaction set<T>(
    DocumentReference<T> reference,
    T data, [
    SetOptions? options,
  ]) {
    changes[reference.id] = Map<String, dynamic>.from(data as Map);
    return this;
  }
}

class _Store extends Fake implements FirebaseFirestore {
  final documents = <String, Map<String, dynamic>>{};
  bool hasCommitFailure = false;
  int transactions = 0;
  void Function()? onRead;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    expect(path, 'users/A/transactions');
    return _Collection();
  }

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    transactions++;
    final transaction = _Transaction(this);
    final result = await handler(transaction);
    if (hasCommitFailure) throw StateError('connection lost before commit');
    documents.addAll(transaction.changes);
    return result;
  }
}

void main() {
  final time = DateTime.utc(2026, 12, 20);
  List<VersionedSyncRecord> records() => [
    for (final id in ['out', 'in'])
      VersionedSyncRecord(
        localId: id,
        data: {'amount': 100},
        lastModifiedAt: time,
      ),
  ];

  test('both legs use one cloud transaction', () async {
    final store = _Store();
    final result = await FirestoreSyncService.withFirestore(
      store,
    ).syncVersionedRecords(userId: 'A', records: records());
    expect(store.transactions, 1);
    expect(store.documents.keys, ['out', 'in']);
    expect(result.keys, ['out', 'in']);
  });

  test('commit failure leaves neither cloud leg', () async {
    final store = _Store()..hasCommitFailure = true;
    await expectLater(
      FirestoreSyncService.withFirestore(
        store,
      ).syncVersionedRecords(userId: 'A', records: records()),
      throwsStateError,
    );
    expect(store.documents, isEmpty);
  });

  test('a newer complete cloud group wins together', () async {
    final store = _Store();
    for (final id in ['out', 'in']) {
      store.documents[id] = {
        'amount': 200,
        'lastModifiedAt': time
            .add(const Duration(minutes: 1))
            .toIso8601String(),
      };
    }
    final result = await FirestoreSyncService.withFirestore(
      store,
    ).syncVersionedRecords(userId: 'A', records: records());
    expect(result.values.map((value) => value.cloudWinner?['amount']), [
      200,
      200,
    ]);
  });

  test(
    'ending and reentering the same account invalidates the old transaction',
    () async {
      final store = _Store();
      final service = FirestoreSyncService.withFirestore(store);
      store.onRead = () {
        service.stopUser('A');
        service.allowUser('A');
      };
      await expectLater(
        service.syncVersionedRecords(userId: 'A', records: records()),
        throwsA(isA<SyncException>()),
      );
      expect(store.documents, isEmpty);
    },
  );
}
