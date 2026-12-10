import 'dart:async';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/features/firestore/enum/logout_block.dart';
import 'package:domain_features/features/firestore/enum/logout_result.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../features/profile/data/services/account_settings_sync.dart';
import 'connectivity_monitor.dart';
import 'financial_cache_reset.dart';
import 'ledger_push_service.dart';
import 'pending_cloud_deletes.dart';
import 'pending_record_counter.dart';
import 'plan_push_service.dart';
import 'push_coalescer.dart';
import 'remote_pull_service.dart';
import 'serial_queue.dart';
import 'sync_activity_tracker.dart';
import 'synced_collections.dart';

export 'enum/logout_block.dart';
export 'enum/logout_result.dart';

@lazySingleton
class FinancialDataSyncService {
  final FirestoreSyncService _syncService;
  final SessionContract _session;
  final InternetConnection _connection;
  late final ConnectivityMonitor _connectivity = ConnectivityMonitor(
    _connection,
  );
  final FinancialCacheReset _cache;
  final LedgerPushService _ledgerPush;
  final PlanPushService _planPush;
  final RemotePullService _remotePull;

  FinancialDataSyncService(
    this._syncService,
    this._session,
    this._connection,
    this._cache,
    this._ledgerPush,
    this._planPush,
    this._remotePull,
    this._refresh,
    this._accountSettings,
  );

  final FinancialRefreshProvider _refresh;
  final AccountSettingsSync _accountSettings;

  bool get _hasAuthenticated => _session.currentUser != null;

  String? get _userId => _session.currentUser?.id;

  /// Whether the device currently has internet access (see
  /// [ConnectivityMonitor]); kept live by [startWatching].
  RxBool get hasOnline => _connectivity.hasOnline;

  /// Local changes not yet in the cloud (records, queued deletes, account
  /// settings); drives the sync-status icon. Recomputed after every
  /// [syncAll], which every write already fires.
  final RxInt pendingCount = 0.obs;

  /// Whether a push or pull is running — also drives the sync icon. A pull
  /// can take tens of seconds, and [pendingCount] is only recomputed *after* a
  /// sync, so on its own the icon would sit on "synced" during a long pull.
  final RxBool hasSyncing = false.obs;

  late final SyncActivityTracker _activity = SyncActivityTracker(hasSyncing);
  final PushCoalescer _pushes = PushCoalescer();
  final SerialQueue _transitions = SerialQueue();

  // ignore: cancel_subscriptions
  StreamSubscription<CcUserEntity?>? _sessionSubscription;
  String? _observedUserId;

  /// Starts watching connectivity in the background and seeds the initial
  /// [pendingCount]. Call once at app boot (mirrors `NotificationService
  /// .ensureInitialized()`); safe to call more than once.
  void startWatching() {
    _connectivity.watch((online) {
      if (online && pendingCount.value > 0) {
        unawaited(syncAll());
      }
    });
    _sessionSubscription ??= _session.userStream.listen(_handleSessionChange);
    pendingCount.value = _countPending();
    unawaited(
      _connectivity.probe().then((online) {
        if (online && pendingCount.value > 0) {
          unawaited(syncAll());
        }
      }),
    );
  }

  /// Observes the session and drives cache transitions.
  ///
  /// The sign-out branch is deliberately **non-destructive**. Firebase can
  /// emit a sign-out for reasons that have nothing to do with the user asking
  /// to leave — token revocation, credential clearing, account removal — and
  /// none of those are gated on [pendingCount]. Deleting the cache here would
  /// throw away unsynced records the user never got the chance to back up.
  ///
  /// The only place a successful, fully-synced logout wipes the cache is
  /// [logoutSafely], which verifies `pendingCount == 0` first. An unsolicited
  /// sign-out therefore only blanks the in-memory state and keeps the records
  /// on disk, ready for the same user to sign back in.
  Future<void> _handleSessionChange(CcUserEntity? user) {
    final nextUserId = user?.id;
    if (nextUserId == null && _observedUserId == null) return Future.value();
    if (nextUserId == _observedUserId) return Future.value();

    return _transitions.enqueue(() async {
      if (nextUserId == null) {
        // Signed out without a verified sync — forget the live user, keep the
        // records so they can still be pushed if the same user returns.
        _observedUserId = null;
        await _refresh.releaseAllLoaded();
        return;
      }

      if (_observedUserId != null && _observedUserId != nextUserId) {
        await _clearFinancialCache();
      }
      final previousOwner = PrjAppStorage.instance.financialDataOwnerId;
      await _ensureCacheOwner(nextUserId);
      _observedUserId = nextUserId;
      // A returning account may have local writes that were made while the
      // auth stream was unavailable. Push those records before pulling so a
      // stale cloud snapshot cannot win the merge.
      if (previousOwner == nextUserId) {
        await syncAll();
      }
      // Settings first: the book currency must match before records arrive.
      await _accountSettings.adoptAccount();
      // `pullFromFirestore()` refreshes the loaded controllers itself once the
      // merge completes, so the UI is updated from the post-pull Hive state.
      await pullFromFirestore();
    });
  }

  /// Completes the authenticated account handshake in a deterministic order.
  ///
  /// Guest-owned records are discarded by [_ensureCacheOwner] and are never
  /// uploaded. Records already owned by this Firebase UID are pushed first,
  /// then the cloud state is merged into Hive.
  Future<void> syncAuthenticatedData() {
    return _transitions.enqueue(() async {
      final userId = _userId;
      if (userId == null) return;

      final previousOwner = PrjAppStorage.instance.financialDataOwnerId;
      await _ensureCacheOwner(userId);
      _observedUserId = userId;
      if (previousOwner == userId) {
        await syncAll();
      }
      await _accountSettings.adoptAccount();
      await pullFromFirestore();
    });
  }

  Future<void> _clearFinancialCache() =>
      _cache.clear().whenComplete(_resetCount);

  Future<void> _ensureCacheOwner(String userId) async {
    if (await _cache.ensureOwner(userId)) _resetCount();
  }

  Future<void> _resetAfterLogout() =>
      _cache.resetAfterLogout().whenComplete(_resetCount);

  void _resetCount() => pendingCount.value = 0;

  /// Whether the user is currently allowed to sign out.
  bool canLogout() => logoutBlock == null;

  /// Null when sign-out is allowed, otherwise the reason it is blocked.
  /// Surfaced verbatim to the user by the Profile screen.
  ///
  /// Reads [pendingCount] rather than recomputing so an `Obx` in the UI
  /// rebuilds when either connectivity or the unsynced count changes. The
  /// authoritative check happens in [logoutSafely], which re-counts.
  ///
  /// Null when there is no session (the Profile screen hides the button for
  /// guests).
  LogoutBlock? get logoutBlock => LogoutBlock.evaluate(
    hasAuthenticated: _hasAuthenticated,
    online: hasOnline.value,
    pending: pendingCount.value,
  );

  /// Runs the full sign-out handshake.
  ///
  /// Probes the real connection, pushes any pending/failed records, and only
  /// then signs out. Reaching the end means `pendingCount == 0` was verified,
  /// i.e. every record already lives in Firestore — so the local cache is then
  /// cleared. Keeping it would only repaint the previous account's balances
  /// into the still-mounted shell, since the app deliberately stays on the
  /// current tab instead of routing to Login.
  ///
  /// The failure paths return *before* signing out and leave the cache
  /// untouched, so an offline or unsynced logout still cannot lose data.
  Future<LogoutResult> logoutSafely() async {
    if (!_hasAuthenticated) {
      // Nothing to end. Signing out again would be a no-op, and running the
      // cache clear would silently destroy a guest's local records — they
      // belong to no account, so there is nothing to protect them from and
      // nowhere to push them to. They stay put until an account signs in.
      return LogoutResult.success;
    }

    // Always trust the probe over the cached Rx value.
    if (!await _connectivity.probe()) {
      return LogoutResult.offline;
    }

    if (_countPending() > 0) {
      await syncAll();
    }

    if (_countPending() > 0) {
      return LogoutResult.pendingSync;
    }

    await _session.clearSession();

    // Signed out and fully backed up: drop the cache so the next account
    // cannot read it. Serialised against any in-flight session transition, and
    // the refresh leaves the mounted controllers showing a fresh, empty state
    // (WalletLocalDataSource re-seeds Cash + Bank at 0) instead of the
    // previous user's balances.
    await _transitions.enqueue(_resetAfterLogout);
    return LogoutResult.success;
  }

  /// Deletes the user's cloud data right before the account (throws to stop
  /// it); pushes stay paused until [resumePushes] so none re-creates a record.
  Future<void> deleteCloudData() async {
    final userId = _userId;
    '[DeleteAccount] cloud data: pausing pushes, user=${userId != null}'.Log();
    if (userId == null) return;
    await _pushes.pause();
    await _syncService.deleteAllUserData(
      userId: userId,
      collectionNames: SyncedCollections.all,
    );
  }

  void resumePushes() => _pushes.resume();

  /// After account deletion: the same full local reset as a completed logout.
  Future<void> handleAccountDeleted() =>
      _transitions.enqueue(_resetAfterLogout);

  static const String _tag = 'FinancialDataSyncService';

  /// Pushes every pending/failed record to the cloud. Bursts of requests share
  /// one run (see [PushCoalescer]).
  Future<void> syncAll() => _pushes.request(() => _activity.track(_runSyncAll));

  Future<void> _runSyncAll() async {
    try {
      final userId = _userId;
      if (userId != null && await _connection.hasInternetAccess) {
        await PendingCloudDeletes.flush(_syncService, userId);
        await _ledgerPush.pushPending();
        await _planPush.pushPending();
        await _accountSettings.push();
      }
    } catch (e) {
      'syncAll failed: $e'.Log('FinancialDataSyncService');
    } finally {
      pendingCount.value = _countPending();
    }
  }

  /// Unsynced financial records plus the account settings, if changed.
  int _countPending() =>
      PendingRecordCounter.count() + _accountSettings.pendingCount;

  /// Merges the current user's Firestore state into Hive and refreshes the UI.
  ///
  /// Tracked by [hasSyncing]; the work itself lives in [_runPull].
  Future<void> pullFromFirestore() => _activity.track(_runPull);

  Future<void> _runPull() async {
    final userId = _userId;
    if (userId == null || !await _connection.hasInternetAccess) return;
    await _remotePull.pullAndRefresh(userId);
  }
}
