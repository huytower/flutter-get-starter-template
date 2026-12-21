part of 'firestore_sync_service.dart';

extension _FirestoreRecordBatch on FirestoreSyncService {
  Future<Map<String, ({String remoteId, Map<String, dynamic>? cloudWinner})>>
  _syncRecordBatch(String userId, List<VersionedSyncRecord> records) async {
    final epoch = _userEpochs[userId] ?? 0;
    _requireActiveUser(userId, epoch);
    final collection = _firestore.collection(
      getUserCollectionPath(userId, 'transactions'),
    );
    final references = [
      for (final record in records)
        collection.doc(record.remoteId ?? record.localId),
    ];
    return _firestore.runTransaction((transaction) async {
      final documents = [
        for (final reference in references) await transaction.get(reference),
      ];
      _requireActiveUser(userId, epoch);
      DateTime? localTime;
      DateTime? cloudTime;
      for (var index = 0; index < records.length; index++) {
        final time = records[index].lastModifiedAt;
        if (time != null && (localTime == null || time.isAfter(localTime)))
          localTime = time;
        final value = documents[index].data()?['lastModifiedAt'];
        final remoteTime = value is String ? DateTime.tryParse(value) : null;
        if (remoteTime != null &&
            (cloudTime == null || remoteTime.isAfter(cloudTime)))
          cloudTime = remoteTime;
      }
      final hasCloudWinner =
          cloudTime != null &&
          (localTime == null || !localTime.isAfter(cloudTime));
      if (hasCloudWinner && documents.any((document) => !document.exists)) {
        throw SyncException('Incomplete newer transaction group');
      }
      final result =
          <String, ({String remoteId, Map<String, dynamic>? cloudWinner})>{};
      for (var index = 0; index < records.length; index++) {
        final record = records[index];
        final reference = references[index];
        if (!hasCloudWinner) {
          transaction.set(reference, {
            ...record.data,
            'localId': record.localId,
            'lastModifiedAt': localTime?.toUtc().toIso8601String(),
            'syncedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        result[record.localId] = (
          remoteId: reference.id,
          cloudWinner: hasCloudWinner
              ? {...documents[index].data()!, 'remoteId': reference.id}
              : null,
        );
      }
      return result;
    });
  }
}
