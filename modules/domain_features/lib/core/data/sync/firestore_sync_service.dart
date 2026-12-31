import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../../features/firestore/financial_command_sync.dart';
import 'account_cleanup_stage.dart';
import 'financial_account_deletion.dart';
import 'firestore_cache_lifecycle.dart';
import 'sync_exception.dart';
import 'versioned_sync_record.dart';

export 'sync_exception.dart';

part 'firestore_record_batch.dart';
part 'firestore_user_stream.dart';

/// Base service for synchronizing data between Hive and Firestore.
///
/// This service provides offline-first synchronization with automatic conflict resolution
/// using last-write-wins strategy based on timestamps.
@lazySingleton
class FirestoreSyncService {
  FirestoreSyncService(this._cache, this.commandSync, this._accountDeletion)
    : _firestoreOverride = null;

  FirestoreSyncService.withFirestore(FirebaseFirestore firestore)
    : _firestoreOverride = firestore,
      _cache = null,
      commandSync = null,
      _accountDeletion = null;

  final FinancialCommandSync? commandSync;
  final FinancialAccountDeletion? _accountDeletion;
  final FirebaseFirestore? _firestoreOverride;
  final FirestoreCacheLifecycle? _cache;
  final _testStage = ValueNotifier(AccountCleanupStage.idle);
  ValueNotifier<AccountCleanupStage> get cleanupStage =>
      _cache?.stage ?? _testStage;
  bool get hasPendingCleanup => _cache?.hasBlocked ?? false;
  Future<void> beginAccountCleanup() =>
      _cache?.beginAccountCleanup() ?? Future.value();
  Future<void> completeAccountCleanup() =>
      _cache?.completeAccountCleanup() ?? Future.value();

  Future<void> trackCleanupStep(String step, Future<void> Function() action) =>
      _cache?.diagnostics.runStep(step, action) ?? action();
  Future<void> clearLocalPersistence() => _cache?.clear() ?? Future.value();
  Future<void> recoverLocalPersistence() => _cache?.recover() ?? Future.value();
  final Set<String> _stoppedUsers = {};
  final Map<String, int> _userEpochs = {};
  final Map<String, Set<void Function()>> _streamStops = {};

  void stopUser(String userId) {
    _stoppedUsers.add(userId);
    for (final stop in _streamStops.remove(userId) ?? <void Function()>{}) {
      stop();
    }
    _userEpochs[userId] = (_userEpochs[userId] ?? 0) + 1;
  }

  void allowUser(String userId) => _stoppedUsers.remove(userId);

  void _requireActiveUser(String userId, [int? epoch]) {
    if (_stoppedUsers.contains(userId) ||
        (epoch != null && epoch != (_userEpochs[userId] ?? 0)))
      throw SyncException('Session ended');
  }

  FirebaseFirestore get _firestore {
    if (_cache?.hasBlocked ?? false)
      throw SyncException('Cache cleanup required');
    return _firestoreOverride ?? _cache!.client;
  }

  /// Collection path for user-specific data.
  String getUserCollectionPath(String userId, String collectionName) {
    return 'users/$userId/$collectionName';
  }

  /// Syncs a local entity to Firestore.
  ///
  /// Returns the remote document ID if successful, null otherwise.
  Future<String?> syncToFirestore<T>({
    required String userId,
    required String collectionName,
    required String localId,
    required Map<String, dynamic> data,
    String? remoteId,
    DateTime? lastSyncedAt,
  }) async {
    final epoch = _userEpochs[userId] ?? 0;
    try {
      _requireActiveUser(userId, epoch);
      final collectionPath = getUserCollectionPath(userId, collectionName);
      final collection = _firestore.collection(collectionPath);

      // Add sync metadata to the data
      final syncData = {
        ...data,
        'localId': localId,
        'syncedAt': FieldValue.serverTimestamp(),
        'lastModifiedAt': DateTime.now().toIso8601String(),
      };

      if (remoteId != null) {
        // Update existing document
        final doc = await collection.doc(remoteId).get();
        if (doc.exists) {
          final remoteData = doc.data() as Map<String, dynamic>;
          final remoteModifiedAt = remoteData['lastModifiedAt'] as String?;

          // Conflict resolution: use last-write-wins
          if (remoteModifiedAt != null && lastSyncedAt != null) {
            final remoteTime = DateTime.parse(remoteModifiedAt);
            if (remoteTime.isAfter(lastSyncedAt)) {
              // Remote is newer, don't overwrite
              return remoteId;
            }
          }

          _requireActiveUser(userId, epoch);
          await collection.doc(remoteId).update(syncData);
          return remoteId;
        } else {
          // Document doesn't exist remotely, recreate it under the same id so
          // that repeat pushes stay idempotent instead of duplicating.
          _requireActiveUser(userId, epoch);
          await collection.doc(remoteId).set(syncData);
          return remoteId;
        }
      } else {
        // Create new document using the local id as the document id. Using
        // `collection.add()` here would allocate a random auto-id, so every
        // repeated push of the same local record spawned a new duplicate.
        _requireActiveUser(userId);
        await collection.doc(localId).set(syncData);
        return localId;
      }
    } catch (e) {
      throw SyncException('Failed to sync to Firestore: $e');
    }
  }

  Future<Map<String, ({String remoteId, Map<String, dynamic>? cloudWinner})>>
  syncVersionedRecords({
    required String userId,
    required List<VersionedSyncRecord> records,
  }) => _syncRecordBatch(userId, records);

  /// Compares the stored edit timestamps and writes in one cloud transaction.
  /// A tie keeps the existing document, including when retrying the same edit.
  Future<({String remoteId, Map<String, dynamic>? cloudWinner})>
  syncVersionedRecord({
    required String userId,
    required String collectionName,
    required String localId,
    required Map<String, dynamic> data,
    required DateTime? lastModifiedAt,
    String? remoteId,
  }) async {
    final epoch = _userEpochs[userId] ?? 0;
    try {
      _requireActiveUser(userId, epoch);
      final collection = _firestore.collection(
        getUserCollectionPath(userId, collectionName),
      );
      final reference = collection.doc(remoteId ?? localId);
      return await _firestore.runTransaction((transaction) async {
        final cloudData = (await transaction.get(reference)).data();
        final cloudTimestamp = cloudData?['lastModifiedAt'];
        final cloudModifiedAt = cloudTimestamp is String
            ? DateTime.tryParse(cloudTimestamp)
            : null;
        if (cloudData != null &&
            cloudModifiedAt != null &&
            (lastModifiedAt == null ||
                !lastModifiedAt.isAfter(cloudModifiedAt))) {
          return (
            remoteId: reference.id,
            cloudWinner: {...cloudData, 'remoteId': reference.id},
          );
        }

        _requireActiveUser(userId, epoch);
        transaction.set(reference, {
          ...data,
          'localId': localId,
          'lastModifiedAt': lastModifiedAt?.toUtc().toIso8601String(),
          'syncedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return (remoteId: reference.id, cloudWinner: null);
      });
    } catch (e) {
      throw SyncException('Failed to sync to Firestore: $e');
    }
  }

  /// Fetches data from Firestore for a user.
  Future<List<Map<String, dynamic>>> fetchFromFirestore({
    required String userId,
    required String collectionName,
  }) async {
    try {
      _requireActiveUser(userId);
      final collectionPath = getUserCollectionPath(userId, collectionName);
      final snapshot = await _firestore.collection(collectionPath).get();

      final docs = snapshot.docs.map((doc) {
        final data = doc.data();
        data['remoteId'] = doc.id;
        return data;
      }).toList();

      return docs;
    } catch (e) {
      throw SyncException('Failed to fetch from Firestore: $e');
    }
  }

  /// Deletes a document from Firestore.
  Future<void> deleteFromFirestore({
    required String userId,
    required String collectionName,
    required String remoteId,
  }) async {
    try {
      _requireActiveUser(userId);
      final collectionPath = getUserCollectionPath(userId, collectionName);
      await _firestore.collection(collectionPath).doc(remoteId).delete();
    } catch (e) {
      throw SyncException('Failed to delete from Firestore: $e');
    }
  }

  /// Deletes every document in [collectionNames] under the user's path, for
  /// account deletion. Works in batches (Firestore caps a batch at 500
  /// writes) and repeats until each collection is empty.
  ///
  /// Reads from the server only: the default read falls back to the local
  /// cache when the server is unreachable, which would delete just the cached
  /// documents and leave the rest in the cloud. Offline therefore throws, and
  /// each collection is read back afterwards to prove it is empty.
  Future<void> deleteAllUserData({
    required String userId,
    required List<String> collectionNames,
  }) async {
    if (await _accountDeletion?.deleteIfMigrated(userId) ?? false) return;
    const batchSize = 400;
    const fromServer = GetOptions(source: Source.server);
    try {
      for (final name in collectionNames) {
        final collection = _firestore.collection(
          getUserCollectionPath(userId, name),
        );
        var deleted = 0;
        while (true) {
          final snapshot = await collection.limit(batchSize).get(fromServer);
          if (snapshot.docs.isEmpty) break;
          final batch = _firestore.batch();
          for (final doc in snapshot.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
          deleted += snapshot.docs.length;
        }
        final left = (await collection.limit(1).get(fromServer)).docs.length;
        '[DeleteAccount] cloud $name: deleted $deleted, left $left'.Log(_tag);
        if (left > 0) throw SyncException('$name still has documents');
      }
    } catch (e) {
      '[DeleteAccount] cloud delete failed: $e'.Log(_tag);
      throw SyncException('Failed to delete user data from Firestore: $e');
    }
  }

  static const String _tag = 'FirestoreSyncService';

  /// Listens to real-time updates from Firestore.
  Stream<List<Map<String, dynamic>>> streamFromFirestore({
    required String userId,
    required String collectionName,
  }) {
    _requireActiveUser(userId);
    final epoch = _userEpochs[userId] ?? 0;
    final collectionPath = getUserCollectionPath(userId, collectionName);
    return _watchUser(
      userId,
      epoch,
      _firestore.collection(collectionPath).snapshots(),
    );
  }
}
