import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import '../../features/budget_limit/data/models/budget_limit_model.dart';
import '../../features/category/data/models/category_model.dart';
import '../../features/liability/data/models/liability_model.dart';
import '../../features/reconciliation/data/models/reconciliation_model.dart';
import '../../features/transaction/data/models/transaction_model.dart';
import '../../features/wallet/data/models/wallet_hive_model.dart';
import 'financial_sync_models.dart';
import 'pending_cloud_deletes.dart';
import 'remote_deletion_applier.dart';

/// Pulls what changed in Firestore into the Hive boxes: deletions first, then
/// each collection, newest write wins.
@lazySingleton
class RemotePullService {
  RemotePullService(
    this._syncService,
    this._session,
    this._remoteDeletions,
    this._refresh,
  );

  final FirestoreSyncService _syncService;
  final SessionContract _session;
  final RemoteDeletionApplier _remoteDeletions;
  final FinancialRefreshProvider _refresh;

  static const String _tag = 'FinancialDataSyncService';

  bool get _hasAuthenticated => _session.currentUser != null;

  /// Pulls everything, then refreshes the loaded screens. The pull changed the
  /// Hive boxes, so anything already rendered from them is stale; refreshing
  /// here keeps "the UI mirrors Hive after a pull" true for every caller.
  Future<void> pullAndRefresh(String userId) async {
    try {
      await pullAll(userId);
      await _refresh.refreshAllLoaded();
    } catch (e) {
      'pullFromFirestore failed: $e'.Log(_tag);
    }
  }

  /// Deletions first, so a record deleted on another device is gone before
  /// the merges could treat the local copy as something to keep.
  Future<void> pullAll(String userId) async {
    await _applyRemoteDeletions(userId);
    await _pull<WalletHiveModel>(
      userId,
      PrjHiveBox.WALLET_BOX_NAME,
      'wallets',
      WalletHiveModel.fromFirestoreData,
    );
    await _pull<TransactionModel>(
      userId,
      PrjHiveBox.TRANSACTION_BOX_NAME,
      'transactions',
      TransactionModel.fromFirestoreData,
    );
    await _pull<BudgetLimitModel>(
      userId,
      PrjHiveBox.BUDGET_BOX_NAME,
      'budgets',
      BudgetLimitModel.fromFirestoreData,
    );
    await _pull<ReconciliationModel>(
      userId,
      PrjHiveBox.RECONCILIATION_BOX_NAME,
      'reconciliations',
      ReconciliationModel.fromFirestoreData,
    );
    await _pull<CategoryModel>(
      userId,
      PrjHiveBox.CATEGORY_BOX_NAME,
      'categories',
      CategoryModel.fromFirestoreData,
    );
    await _pull<LiabilityModel>(
      userId,
      PrjHiveBox.LIABILITY_BOX_NAME,
      'loans',
      LiabilityModel.fromFirestoreData,
    );
  }

  Future<void> _applyRemoteDeletions(String userId) async {
    try {
      await _remoteDeletions.apply(userId);
    } catch (e) {
      'remote deletions failed: $e'.Log(_tag);
    }
  }

  Future<void> _pull<T>(
    String userId,
    String boxName,
    String collectionName,
    T Function(Map<String, dynamic>, String) fromFirestore,
  ) async {
    final box = await _openBox<T>(boxName);
    if (box == null) return;
    await _pullAndMerge<T>(
      userId: userId,
      collectionName: collectionName,
      box: box,
      fromFirestore: fromFirestore,
    );
  }

  Future<Box<T>?> _openBox<T>(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        return Hive.box<T>(boxName);
      }
      return await Hive.openBox<T>(boxName);
    } catch (e) {
      'Failed to open box $boxName: $e'.Log(_tag);
      return null;
    }
  }

  Future<void> _pullAndMerge<T>({
    required String userId,
    required String collectionName,
    required Box<T> box,
    required T Function(Map<String, dynamic>, String) fromFirestore,
  }) async {
    if (!_hasAuthenticated) return;
    try {
      final changes = await _syncService.fetchChanges(
        userId: userId,
        collectionName: collectionName,
      );

      for (final data in changes.docs) {
        final localId = data['localId'] as String;
        final existing = box.get(localId);
        // Deleted here, cloud delete still queued: never pull it back.
        if (PendingCloudDeletes.has(collectionName, localId)) continue;
        if (existing == null) {
          final model = fromFirestore(data, localId);
          await box.put(localId, model);
        } else {
          final remoteModifiedAt = data['lastModifiedAt'] as String?;
          final parsedRemote = remoteModifiedAt != null
              ? DateTime.tryParse(remoteModifiedAt)
              : null;

          final localModifiedAt = FinancialSyncModels.lastModifiedAt(existing);

          if (localModifiedAt == null ||
              (parsedRemote != null && parsedRemote.isAfter(localModifiedAt))) {
            final model = fromFirestore(data, localId);
            await box.put(localId, model);
          }
        }
      }
      // Only once everything above merged: a failed pull is repeated.
      await changes.commit();
    } catch (e) {
      'Pull failed for $collectionName: $e'.Log(_tag);
    }
  }
}
