import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/features/firestore/enum/sync_status.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import '../budget_limit/data/models/budget_limit_model.dart';
import '../category/data/models/category_model.dart';
import '../liability/data/models/liability_model.dart';
import '../reconciliation/data/models/reconciliation_model.dart';
import '../wallet/data/models/wallet_hive_model.dart';

/// Removes from this device the records the user deleted on another one.
///
/// A delete hard-removes the record, so a device that still holds it cannot
/// tell "deleted elsewhere" from "never uploaded". Each synced delete therefore
/// leaves a tombstone in the cloud (`PendingCloudDeletes.flush`); this reads
/// them and drops the matching local records: wallets, categories, loans,
/// reconciliations and budgets. Transactions are not covered: they are
/// soft-deleted and sync as ordinary edits.
///
/// A local record that has changes still to upload, or was changed after the
/// delete, is kept: the newer edit wins, as everywhere in the sync.
@lazySingleton
class RemoteDeletionApplier {
  RemoteDeletionApplier(this._cloud);

  final FirestoreSyncService _cloud;

  /// Applies the tombstones of [userId] not seen yet. Returns whether any record was
  /// removed (the screens then need a refresh).
  Future<bool> apply(String userId) async {
    final changes = await _cloud.fetchDeletions(userId);
    var hasRemoved = false;
    for (final tombstone in changes.docs) {
      final collection = tombstone['collection'] as String?;
      final documentId = tombstone['documentId'] as String?;
      final deletedAt = DateTime.tryParse(
        tombstone['deletedAt'] as String? ?? '',
      );
      if (collection == null || documentId == null || deletedAt == null) {
        continue;
      }
      if (await _remove(collection, documentId, deletedAt)) hasRemoved = true;
    }
    await changes.commit();
    return hasRemoved;
  }

  Future<bool> _remove(
    String collection,
    String documentId,
    DateTime deletedAt,
  ) async {
    switch (collection) {
      case 'wallets':
        return _removeFrom<WalletHiveModel>(
          PrjHiveBox.WALLET_BOX_NAME,
          documentId,
          deletedAt,
          (m) => (m.lastModifiedAt, m.syncMetadata.status),
        );
      case 'categories':
        return _removeFrom<CategoryModel>(
          PrjHiveBox.CATEGORY_BOX_NAME,
          documentId,
          deletedAt,
          (m) => (m.lastModifiedAt, m.syncMetadata.status),
        );
      case 'loans':
        return _removeFrom<LiabilityModel>(
          PrjHiveBox.LIABILITY_BOX_NAME,
          documentId,
          deletedAt,
          (m) => (m.lastModifiedAt, m.syncMetadata.status),
        );
      case 'reconciliations':
        return _removeFrom<ReconciliationModel>(
          PrjHiveBox.RECONCILIATION_BOX_NAME,
          documentId,
          deletedAt,
          (m) => (m.lastModifiedAt, m.syncMetadata.status),
        );
      case 'budgets':
        return _removeFrom<BudgetLimitModel>(
          PrjHiveBox.BUDGET_BOX_NAME,
          documentId,
          deletedAt,
          (m) => (m.lastModifiedAt, m.syncMetadata.status),
        );
    }
    return false;
  }

  Future<bool> _removeFrom<T>(
    String boxName,
    String documentId,
    DateTime deletedAt,
    (DateTime?, SyncStatus) Function(T model) stateOf,
  ) async {
    if (!Hive.isBoxOpen(boxName)) return false;
    final box = Hive.box<T>(boxName);
    final model = box.get(documentId);
    if (model == null) return false;

    final (modifiedAt, status) = stateOf(model);
    if (status != SyncStatus.synced) return false;
    if (modifiedAt != null && modifiedAt.isAfter(deletedAt)) return false;

    await box.delete(documentId);
    '[SYNC] removed $documentId from $boxName (deleted on another device)'.Log(
      'RemoteDeletionApplier',
    );
    return true;
  }
}
