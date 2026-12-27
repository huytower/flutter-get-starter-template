import 'dart:async';

import 'package:app_config/core/config/app/prj_env.dart';
import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_opener.dart';
import 'package:cc_bridge/export_cc_bridge.dart' hide getIt;
import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/contracts/financial_refresh_provider.dart';
import 'package:domain_features/core/data/sync/firestore_sync_service.dart';
import 'package:domain_features/features/firestore/enum/logout_block.dart';
import 'package:domain_features/features/firestore/enum/logout_result.dart';
import 'package:domain_features/features/firestore/enum/sync_status.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../../core/data/sync/account_cleanup_stage.dart';
import '../../features/budget_limit/data/datasources/budget_limit_sync_datasource.dart';
import '../../features/budget_limit/data/models/budget_limit_model.dart';
import '../../features/category/data/datasources/category_sync_datasource.dart';
import '../../features/category/data/models/category_model.dart';
import '../../features/liability/data/datasources/liability_sync_datasource.dart';
import '../../features/liability/data/models/liability_model.dart';
import '../../features/profile/data/services/account_settings_sync.dart';
import '../../features/reconciliation/data/datasources/reconciliation_sync_datasource.dart';
import '../../features/reconciliation/data/models/reconciliation_model.dart';
import '../../features/transaction/data/datasources/transaction_sync_datasource.dart';
import '../../features/transaction/data/models/transaction_model.dart';
import '../../features/wallet/data/datasources/wallet_sync_datasource.dart';
import '../../features/wallet/data/models/wallet_hive_model.dart';
import 'financial_command_entry.dart';
import 'pending_cloud_deletes.dart';
import 'pending_record_counter.dart';
import 'synced_collections.dart';
import 'upload_write_back.dart';

export 'enum/logout_block.dart';
export 'enum/logout_result.dart';

part 'financial_account_cleanup.dart';
part 'financial_command_actions.dart';
part 'financial_sync_cache.dart';
part 'financial_sync_pull.dart';
part 'financial_sync_records.dart';
part 'financial_sync_session.dart';
part 'financial_sync_upload.dart';

@lazySingleton
class FinancialDataSyncService {
  final FirestoreSyncService _syncService;
  final SessionContract _session;
  final InternetConnection _connection;
  final WalletSyncDataSource _walletSync;
  final TransactionSyncDataSource _transactionSync;
  final BudgetLimitSyncDataSource _budgetSync;
  final ReconciliationSyncDataSource _reconciliationSync;
  final CategorySyncDataSource _categorySync;
  final LiabilitySyncDatasource _liabilitySync;

  FinancialDataSyncService(
    this._syncService,
    this._session,
    this._connection,
    this._walletSync,
    this._transactionSync,
    this._budgetSync,
    this._reconciliationSync,
    this._categorySync,
    this._liabilitySync,
    this._refresh,
    this._accountSettings,
  );

  final FinancialRefreshProvider _refresh;
  final AccountSettingsSync _accountSettings;

  ({int generation, String? userId}) get sessionRevision =>
      (generation: _sessionEpoch, userId: _userId);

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
    final epoch = _sessionEpoch;
    _activeSyncOps++;
    hasSyncing.value = true;
    try {
      return await task();
    } finally {
      if (epoch == _sessionEpoch) {
        _activeSyncOps--;
        hasSyncing.value = _activeSyncOps > 0;
      }
    }
  }

  // ignore: cancel_subscriptions
  StreamSubscription<InternetStatus>? _connectivitySubscription;

  // ignore: cancel_subscriptions
  StreamSubscription<CcUserEntity?>? _sessionSubscription;
  Future<void>? _accountTransition;
  String? _observedUserId;
  int _sessionEpoch = 0;
  Completer<void> _sessionCancelled = Completer<void>();

  bool _hasSession(String userId, int epoch) =>
      epoch == _sessionEpoch && _userId == userId && !_hasPushesPaused;

  void _cancelOperations() {
    if (PrjEnv.enableFinancialCommands) _syncService.commandSync?.stop();
    _sessionEpoch++;
    _sessionCancelled.complete();
    _sessionCancelled = Completer<void>();
    _pushQueued = false;
    _pushInFlight = false;
    _pushLoop = null;
    _activeSyncOps = 0;
    hasSyncing.value = false;
  }

  Future<bool> _waitForSession(
    Future<void> work,
    String userId,
    int epoch,
  ) async {
    await Future.any([work, _sessionCancelled.future]);
    return _hasSession(userId, epoch);
  }

  /// Box names wired into [_clearFinancialCache].
  ///
  /// `hive_ce` matches a box's registered model by **exact** `Type`
  /// equality, so those two methods cannot iterate [PrjHiveBox.financialBoxes]
  /// generically — the type argument has to be supplied per box. This set is
  /// what makes that wiring auditable: if a seventh financial box is added, the
  /// guard below reports it instead of silently leaving it behind.
  static const Set<String> _typedFinancialBoxes = {
    PrjHiveBox.WALLET_BOX_NAME,
    PrjHiveBox.CATEGORY_BOX_NAME,
    PrjHiveBox.TRANSACTION_BOX_NAME,
    PrjHiveBox.BUDGET_BOX_NAME,
    PrjHiveBox.RECONCILIATION_BOX_NAME,
    PrjHiveBox.LIABILITY_BOX_NAME,
  };

  /// Fails loudly when a financial box has no typed accessor, rather than
  /// letting it be skipped in silence on every logout.
  static void _assertAllFinancialBoxesWired() {
    final unwired = PrjHiveBox.financialBoxes
        .where((name) => !_typedFinancialBoxes.contains(name))
        .toList(growable: false);
    if (unwired.isEmpty) return;
    '⚠️ financial box(es) with no typed accessor — they will never be '
            'cleared on logout: $unwired'
        .Log('FinancialDataSyncService');
  }

  /// Whether the user is currently allowed to sign out.
  bool canLogout() {
    final block = logoutBlock;
    return block == null;
  }

  /// Explicit logout is available while offline or syncing.
  LogoutBlock? get logoutBlock {
    // Keep the existing Obx dependent on the live pending indicator.
    pendingCount.value;
    return null;
  }

  bool _hasPushesPaused = false;
  void resumePushes() => _hasPushesPaused = false;

  Future<void> handleAccountDeleted() => recoverAccountCleanup(force: true);

  /// Login routing waits for cleanup, including a previously failed logout.
  Future<void> prepareForLogin() => _enqueueTransition(() async {
    if (_syncService.hasPendingCleanup) await _completeAccountCleanup();
    if (_hasAuthenticated) return;
    await _syncService.clearLocalPersistence();
  });

  static const String _tag = 'FinancialDataSyncService';

  /// Unsynced financial records plus the account settings, if changed.
  int _countPending() =>
      PendingRecordCounter.count() +
      _accountSettings.pendingCount +
      (PrjEnv.enableFinancialCommands && _userId != null
          ? (_syncService.commandSync?.pendingCount(_userId!) ?? 0)
          : 0);

  /// Merges the current user's Firestore state into Hive and refreshes the UI.
  ///
  /// Tracked by [hasSyncing]; the work itself lives in [_runPull].
  Future<void> pullFromFirestore() => _trackSync(_runPull);

  void startWatching() => _startWatching();
  Future<void> syncAuthenticatedData() => _syncAuthenticatedData();
  Future<LogoutResult> logoutSafely() => _logoutSafely();
  Future<void> deleteCloudData() => _deleteCloudData();
  List<FinancialCommandEntry> get financialCommands => _financialCommands;
  Future<void> dismissFinancialProposal(String id) =>
      _dismissFinancialProposal(id);

  Future<void> syncAll() => _syncAll();
}
