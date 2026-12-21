import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/core/data/sync/generic_sync_datasource.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/sync/versioned_sync_record.dart';
import '../models/transaction_model.dart';

@injectable
class TransactionSyncDataSource {
  final GenericSyncDataSource _delegate;
  final FirestoreSyncService _syncService;

  TransactionSyncDataSource(this._syncService, SessionContract session)
    : _delegate = GenericSyncDataSource(_syncService, session, 'transactions');

  Future<({String remoteId, TransactionModel? cloudWinner})> syncTransaction(
    TransactionModel transaction, {
    required String userId,
    required String localId,
  }) async {
    final result = await _syncService.syncVersionedRecord(
      userId: userId,
      collectionName: 'transactions',
      localId: localId,
      data: transaction.toFirestoreData(),
      remoteId: transaction.remoteId,
      lastModifiedAt: transaction.lastModifiedAt,
    );
    final cloudWinner = result.cloudWinner;
    return (
      remoteId: result.remoteId,
      cloudWinner: cloudWinner == null
          ? null
          : TransactionModel.fromFirestoreData(cloudWinner, localId),
    );
  }

  Future<Map<String, ({String remoteId, TransactionModel? cloudWinner})>>
  syncTransactions(
    List<TransactionModel> models, {
    required String userId,
  }) async {
    final results = await _syncService.syncVersionedRecords(
      userId: userId,
      records: [
        for (final model in models)
          VersionedSyncRecord(
            localId: model.id!,
            data: model.toFirestoreData(),
            lastModifiedAt: model.lastModifiedAt,
            remoteId: model.remoteId,
          ),
      ],
    );
    return {
      for (final entry in results.entries)
        entry.key: (
          remoteId: entry.value.remoteId,
          cloudWinner: entry.value.cloudWinner == null
              ? null
              : TransactionModel.fromFirestoreData(
                  entry.value.cloudWinner!,
                  entry.key,
                ),
        ),
    };
  }

  Future<List<Map<String, dynamic>>> fetchTransactions() => _delegate.fetch();

  Future<void> deleteTransaction(String remoteId) => _delegate.delete(remoteId);

  Stream<List<Map<String, dynamic>>> streamTransactions() => _delegate.stream();
}
