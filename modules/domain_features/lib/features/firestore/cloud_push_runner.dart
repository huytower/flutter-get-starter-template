import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../features/profile/data/services/account_settings_sync.dart';
import 'ledger_push_service.dart';
import 'pending_cloud_deletes.dart';
import 'pending_record_counter.dart';
import 'plan_push_service.dart';
import 'synced_collections.dart';

/// The upload side of the sync: queued deletes, the ledger, the plan and the
/// account settings, in that order, plus the count of what is still waiting.
@lazySingleton
class CloudPushRunner {
  CloudPushRunner(
    this._syncService,
    this._ledgerPush,
    this._planPush,
    this._accountSettings,
    this._connection,
  );

  final FirestoreSyncService _syncService;
  final LedgerPushService _ledgerPush;
  final PlanPushService _planPush;
  final AccountSettingsSync _accountSettings;
  final InternetConnection _connection;

  /// Pushes everything pending for [userId]; does nothing while offline.
  Future<void> pushAll(String userId) async {
    if (!await _connection.hasInternetAccess) return;
    await PendingCloudDeletes.flush(_syncService, userId);
    await _ledgerPush.pushPending();
    await _planPush.pushPending();
    await _accountSettings.push();
  }

  /// Unsynced financial records plus the account settings, if changed.
  int countPending() =>
      PendingRecordCounter.count() + _accountSettings.pendingCount;

  /// Removes every synced collection of [userId] from the cloud (throws).
  Future<void> deleteAllUserData(String userId) =>
      _syncService.deleteAllUserData(
        userId: userId,
        collectionNames: SyncedCollections.all,
      );
}
