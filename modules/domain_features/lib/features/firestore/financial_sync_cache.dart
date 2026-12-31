part of 'financial_data_sync_service.dart';

extension _FinancialSyncCache on FinancialDataSyncService {
  /// Clears one financial box using the model type it was registered with.
  ///
  /// `Hive.box(name)` infers `dynamic`, and `hive_ce` compares `valueType` by
  /// exact equality rather than subtyping, so it throws `HiveError: The box
  /// "wallet" is already open and of type Box<WalletHiveModel>` for every
  /// typed box. The failure is caught per box on purpose: a single throw used
  /// to abort the remaining boxes and the caller still reported success.
  Future<void> _wipeBox<T>(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box<T>(boxName);
        var cleared = 0;
        await _syncService.trackCleanupStep('hive_${boxName}_clear', () async {
          cleared = await box.clear();
        });
        await _syncService.trackCleanupStep(
          'hive_${boxName}_compact',
          box.compact,
        );
        '[CacheWipe] $boxName: $cleared records'.Log(
          FinancialDataSyncService._tag,
        );
      } else {
        await _syncService.trackCleanupStep(
          'hive_${boxName}_delete',
          () => Hive.deleteBoxFromDisk(boxName),
        );
      }
    } on HiveError catch (e) {
      'Cache wipe failed $boxName: $e'.Log('FinancialDataSyncService');
      rethrow;
    }
  }

  Future<void> _clearFinancialCache() async {
    FinancialDataSyncService._assertAllFinancialBoxesWired();
    await _wipeBox<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
    await _wipeBox<CategoryModel>(PrjHiveBox.CATEGORY_BOX_NAME);
    await _wipeBox<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
    await _wipeBox<BudgetLimitModel>(PrjHiveBox.BUDGET_BOX_NAME);
    await _wipeBox<ReconciliationModel>(PrjHiveBox.RECONCILIATION_BOX_NAME);
    await _wipeBox<LiabilityModel>(PrjHiveBox.LIABILITY_BOX_NAME);
    PrjAppStorage.instance
      ..financialDataOwnerId = null
      ..pendingCloudDeletes = null
      ..hasShownGuestLoginFirstReminder = false
      ..hasDismissedGuestLoginFinalWarning = false
      ..guestLoginPromptSessionUid = null;
    await _syncService.trackCleanupStep(
      'local_settings_clear',
      _accountSettings.clearLocal,
    ); // also saves the storage
    pendingCount.value = 0;
  }

  /// Blanks local state: memory (no frame shows old data), boxes, then the
  /// screens re-read the empty boxes. Every step runs even if one fails.
  Future<void> _resetAfterLogout() async {
    Future<void> step(String name, Future<void> Function() run) async {
      try {
        await _syncService.trackCleanupStep(name, run);
        '[LocalReset] $name ok'.Log(FinancialDataSyncService._tag);
      } catch (e) {
        '[LocalReset] $name FAILED: $e'.Log(FinancialDataSyncService._tag);
      }
    }

    await step('release_screens', _refresh.releaseAllLoaded);
    await _clearFinancialCache();
    await step('reload_screens', _refresh.refreshAllLoaded);
  }

  /// Explicit logout discards local unsynced changes, including offline.
  Future<LogoutResult> _logoutSafely() async {
    if (!_hasAuthenticated) return LogoutResult.success;
    _hasPushesPaused = true;
    _syncService.stopUser(_userId!);
    _cancelOperations();
    try {
      await _enqueueTransition(_completeAccountCleanup);
    } catch (_) {
      return LogoutResult.cleanupFailed;
    }
    return LogoutResult.success;
  }

  /// Deletes the user's cloud data right before the account (throws to stop
  /// it); pushes stay paused until [resumePushes] so none re-creates a record.
  Future<void> _deleteCloudData() async {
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
}
