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
import 'financial_cache_reset.dart';
import 'ledger_push_service.dart';
import 'pending_cloud_deletes.dart';
import 'pending_record_counter.dart';
import 'plan_push_service.dart';
import 'remote_pull_service.dart';
import 'synced_collections.dart';

export 'enum/logout_block.dart';
export 'enum/logout_result.dart';

@lazySingleton
class FinancialDataSyncService {
  final FirestoreSyncService _syncService;
  final SessionContract _session;
  final InternetConnection _connection;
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

  /// Whether the device currently has internet access — drives the
  /// sync-status indicator. Kept live by [startWatching].
  ///
  /// Starts pessimistic (`false`) and is corrected by [_probeOnline] before
  /// anything destructive (logout / cache clear) consults it. `onStatusChange`
  /// does not emit an initial value, so a device that boots offline would
  /// otherwise report "online" until connectivity actually changed.
  final RxBool hasOnline = false.obs;

  /// Local changes not yet in the cloud (records, queued deletes, account
  /// settings); drives the sync-status icon. Recomputed after every
  /// [syncAll], which every write already fires.
  final RxInt pendingCount = 0.obs;

  /// Whether a push or pull is running — also drives the sync icon. A pull
  /// can take tens of seconds, and [pendingCount] is only recomputed *after* a
  /// sync, so on its own the icon would sit on "synced" during a long pull.
  final RxBool hasSyncing = false.obs;

  /// Number of overlapping sync operations. A plain flag would flicker off
  /// when, say, a connectivity-triggered [syncAll] overlaps a manual pull.
  int _activeSyncOps = 0;

  /// Whether a coalesced push pass is currently running, and whether another
  /// request arrived while it was. Together these let [syncAll] collapse a
  /// burst of write requests into at most one extra pass.
  bool _pushInFlight = false;
  bool _pushQueued = false;
  Future<void>? _pushLoop;

  /// Runs [task] with [hasSyncing] raised, using a counter so overlapping
  /// operations cannot clear the flag while another is still in flight.
  Future<T> _trackSync<T>(Future<T> Function() task) async {
    _activeSyncOps++;
    hasSyncing.value = true;
    try {
      return await task();
    } finally {
      _activeSyncOps--;
      hasSyncing.value = _activeSyncOps > 0;
    }
  }

  // ignore: cancel_subscriptions
  StreamSubscription<InternetStatus>? _connectivitySubscription;

  // ignore: cancel_subscriptions
  StreamSubscription<CcUserEntity?>? _sessionSubscription;
  Future<void>? _accountTransition;
  String? _observedUserId;

  /// Starts watching connectivity in the background and seeds the initial
  /// [pendingCount]. Call once at app boot (mirrors `NotificationService
  /// .ensureInitialized()`); safe to call more than once.
  void startWatching() {
    _connectivitySubscription ??= _connection.onStatusChange.listen((status) {
      final online = status == InternetStatus.connected;
      hasOnline.value = online;
      if (online && pendingCount.value > 0) {
        unawaited(syncAll());
      }
    });
    _sessionSubscription ??= _session.userStream.listen(_handleSessionChange);
    pendingCount.value = _countPending();
    unawaited(
      _probeOnline().then((online) {
        if (online && pendingCount.value > 0) {
          unawaited(syncAll());
        }
      }),
    );
  }

  /// Asks the connectivity checker for the real current state and mirrors it
  /// into [hasOnline]. Fails closed — if the probe itself throws we treat the
  /// device as offline, because every destructive path keys off this value.
  Future<bool> _probeOnline() async {
    try {
      final online = await _connection.hasInternetAccess;
      hasOnline.value = online;
      return online;
    } catch (e) {
      hasOnline.value = false;
      '[LOGOUT_DEBUG] Connectivity probe failed, treating as offline: $e'.Log(
        'FinancialDataSyncService',
      );
      return false;
    }
  }

  /// Serialises [task] behind any in-flight account transition.
  ///
  /// A cache clear must never interleave with a sign-in transition, otherwise
  /// a wipe could land between another user's `pullFromFirestore()` and the
  /// owner bookkeeping that follows it.
  Future<void> _enqueueTransition(Future<void> Function() task) {
    _accountTransition = (_accountTransition ?? Future.value())
        .then((_) => task())
        .catchError((error) {
          'Account transition failed: $error'.Log('FinancialDataSyncService');
        });
    return _accountTransition!;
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

    return _enqueueTransition(() async {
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
    return _enqueueTransition(() async {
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

  Future<void> _clearFinancialCache() async {
    await _cache.clear();
    pendingCount.value = 0;
  }

  Future<void> _ensureCacheOwner(String userId) async {
    final clearedCache = await _cache.ensureOwner(userId);
    if (clearedCache) pendingCount.value = 0;
  }

  Future<void> _resetAfterLogout() async {
    await _cache.resetAfterLogout();
    pendingCount.value = 0;
  }

  /// Whether the user is currently allowed to sign out.
  bool canLogout() {
    final block = logoutBlock;
    return block == null;
  }

  /// Null when sign-out is allowed, otherwise the reason it is blocked.
  /// Surfaced verbatim to the user by the Profile screen.
  ///
  /// Reads [pendingCount] rather than recomputing so an `Obx` in the UI
  /// rebuilds when either connectivity or the unsynced count changes. The
  /// authoritative check happens in [logoutSafely], which re-counts.
  ///
  /// Returns null when there is no session: there is no sign-out to perform, so
  /// connectivity and unsynced records cannot block anything. Both guards below
  /// only make sense for a user who is *about to lose* access to an account —
  /// and the Profile screen already hides the button for guests.
  LogoutBlock? get logoutBlock {
    final online = hasOnline.value;
    final pending = pendingCount.value;
    if (!_hasAuthenticated) {
      return null;
    } else if (!online) {
      return LogoutBlock.offline;
    } else if (pending > 0) {
      return LogoutBlock.pendingSync;
    } else {
      return null;
    }
  }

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
    if (!await _probeOnline()) {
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
    await _enqueueTransition(_resetAfterLogout);
    return LogoutResult.success;
  }

  /// Deletes the user's cloud data right before the account (throws to stop
  /// it); pushes stay paused until [resumePushes] so none re-creates a record.
  Future<void> deleteCloudData() async {
    final userId = _userId;
    '[DeleteAccount] cloud data: pausing pushes, user=${userId != null}'.Log();
    if (userId == null) return;
    _hasPushesPaused = true;
    await _pushLoop;
    await _syncService.deleteAllUserData(
      userId: userId,
      collectionNames: SyncedCollections.all,
    );
  }

  bool _hasPushesPaused = false;
  void resumePushes() => _hasPushesPaused = false;

  /// After account deletion: the same full local reset as a completed logout.
  Future<void> handleAccountDeleted() => _enqueueTransition(_resetAfterLogout);

  static const String _tag = 'FinancialDataSyncService';

  /// Pushes every pending/failed record to the cloud.
  ///
  /// Repositories call this fire-and-forget after each local write, so a
  /// single user gesture can request it many times in a row (toggling
  /// "full access" alone enables ~19 investment/liability categories, each of
  /// which calls `syncAll()`). Running each request as its own full push means
  /// N overlapping scans of the pending set and N concurrent writers for the
  /// same records. Requests are therefore coalesced: the first caller starts
  /// the run, and every caller arriving while it is in flight shares that same
  /// future instead of starting another. If requests landed while the run was
  /// in flight, one extra pass runs afterwards so records written after their
  /// collection was already scanned are not missed.
  Future<void> syncAll() {
    if (_hasPushesPaused) return Future<void>.value();
    if (_pushInFlight) {
      _pushQueued = true;
      return _pushLoop ?? Future<void>.value();
    }
    return _pushLoop = _pushDrain();
  }

  /// Loops [_runSyncAll] until no further request arrived during a pass.
  Future<void> _pushDrain() async {
    _pushInFlight = true;
    try {
      do {
        _pushQueued = false;
        await _trackSync(_runSyncAll);
      } while (_pushQueued);
    } finally {
      _pushInFlight = false;
      _pushLoop = null;
    }
  }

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
  Future<void> pullFromFirestore() => _trackSync(_runPull);

  Future<void> _runPull() async {
    try {
      final userId = _userId;
      if (userId == null) {
        return;
      }
      if (!await _connection.hasInternetAccess) {
        return;
      }

      // First, so a record deleted on another device is gone before the
      // merges below could treat the local copy as something to keep.
      await _remotePull.pullAll(userId);

      // The pull mutated the Hive boxes, so anything already rendered from
      // them is now stale. Refreshing here (rather than at each call site)
      // makes "UI always mirrors Hive after a pull" an invariant of the pull
      // itself — otherwise correctness depended on which caller remembered to
      // do it, and the bridge's `syncAuthenticatedData()` path silently left
      // the wallet/budget screens showing pre-pull data.
      await _refresh.refreshAllLoaded();
    } catch (e) {
      'pullFromFirestore failed: $e'.Log('FinancialDataSyncService');
    }
  }
}
