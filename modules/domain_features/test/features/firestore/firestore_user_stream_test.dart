// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Firestore implements FirebaseFirestore {
  _Firestore(this.collectionReference);
  final _Collection collectionReference;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      collectionReference;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.changes);
  final StreamController<QuerySnapshot<Map<String, dynamic>>> changes;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #snapshots) return changes.stream;
    return super.noSuchMethod(invocation);
  }
}

void main() {
  test(
    'stopping A cancels its native listener and old streams cannot restart',
    () async {
      final cancellations = <bool>[];
      final changes = StreamController<QuerySnapshot<Map<String, dynamic>>>(
        onCancel: () => cancellations.add(true),
      );
      addTearDown(changes.close);
      final collection = _Collection(changes);
      final service = FirestoreSyncService.withFirestore(
        _Firestore(collection),
      );
      final stream = service.streamFromFirestore(
        userId: 'A',
        collectionName: 'wallets',
      );
      final finished = Completer<void>();
      stream.listen((_) {}, onDone: finished.complete);
      await Future<void>.delayed(Duration.zero);
      service.stopUser('A');
      await finished.future;
      expect(cancellations.length, 1);
      service.allowUser('A');
      expect(await stream.isEmpty, isTrue);
      expect(collection.changes.hasListener, isFalse);
      await collection.changes.close();
    },
  );
}
