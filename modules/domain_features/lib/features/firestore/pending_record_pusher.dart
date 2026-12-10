import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';

import 'enum/sync_status.dart';
import 'financial_sync_models.dart';
import 'upload_write_back.dart';

/// Uploads the `pending` / `failed` records of one Hive box, one by one, and
/// writes the outcome back (`synced`, or `failed` so the record is retried and
/// cannot block sign-out as `pending` forever).
@lazySingleton
class PendingRecordPusher {
  PendingRecordPusher(this._session);

  final SessionContract _session;

  static const String _tag = 'FinancialDataSyncService';

  bool get _hasAuthenticated => _session.currentUser != null;

  /// Pushes every record of [boxName] still to upload, through [syncFn]
  /// (which returns the remote id, or null when nothing was uploaded).
  Future<void> pushBox<T>({
    required String boxName,
    required Future<String?> Function(T) syncFn,
  }) async {
    if (!Hive.isBoxOpen(boxName)) return;
    Box<T> box;
    try {
      box = Hive.box<T>(boxName);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    for (final model in box.values) {
      if (!_hasAuthenticated) return;
      final status = FinancialSyncModels.syncStatusOf(model);
      if (status == SyncStatus.pending || status == SyncStatus.failed) {
        await _pushOne<T>(model: model, syncFn: syncFn, box: box);
      }
    }
  }

  Future<void> _pushOne<T>({
    required T model,
    required Future<String?> Function(T) syncFn,
    required Box<dynamic> box,
  }) async {
    final key = FinancialSyncModels.localId(model);
    if (!_hasAuthenticated || key == null) return;
    try {
      final remoteId = await syncFn(model);
      if (remoteId == null) return;
      await UploadWriteBack.save<T>(
        box,
        key,
        model,
        mark: (current) => FinancialSyncModels.markSynced(current, remoteId),
        keepPending: (marked) =>
            FinancialSyncModels.withSyncStatus(marked, SyncStatus.pending),
      );
    } catch (e) {
      // Don't log expected authentication errors during logout
      if (e.toString().contains('User not authenticated')) return;
      'Sync failed for entity: $e'.Log(_tag);
      // Persisted, or the record stays `pending` forever and blocks sign-out.
      // A version changed meanwhile stays as it is.
      if (identical(box.get(key), model)) {
        await box.put(
          key,
          FinancialSyncModels.withSyncStatus(model, SyncStatus.failed),
        );
      }
    }
  }
}
