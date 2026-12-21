part of 'financial_data_sync_service.dart';

extension _FinancialSyncUpload on FinancialDataSyncService {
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
  Future<void> _syncAll() {
    if (_hasPushesPaused) return Future<void>.value();
    if (_pushInFlight) {
      _pushQueued = true;
      return _pushLoop ?? Future<void>.value();
    }
    return _pushLoop = _pushDrain();
  }

  /// Loops [_runSyncAll] until no further request arrived during a pass.
  Future<void> _pushDrain() async {
    final epoch = _sessionEpoch;
    _pushInFlight = true;
    try {
      do {
        _pushQueued = false;
        await _trackSync(_runSyncAll);
      } while (_pushQueued && epoch == _sessionEpoch && !_hasPushesPaused);
    } finally {
      if (epoch == _sessionEpoch) {
        _pushInFlight = false;
        _pushLoop = null;
      }
    }
  }

  Future<void> _runSyncAll() async {
    try {
      if (PrjEnv.enableFinancialCommands) {
        await _syncService.commandSync?.writeBatch.finished;
      }
      final userId = _userId;
      final epoch = _sessionEpoch;
      if (userId != null &&
          await _connection.hasInternetAccess &&
          _hasSession(userId, epoch)) {
        if (PrjEnv.enableFinancialCommands &&
            _syncService.commandSync != null) {
          final commands = _syncService.commandSync!;
          commands.watch(
            userId,
            () => _hasSession(userId, epoch),
            () => unawaited(syncAll()),
          );
          final hasHandled = await commands.synchronize(
            userId,
            () => _hasSession(userId, epoch),
          );
          if (hasHandled) {
            if (_hasSession(userId, epoch)) await _refresh.refreshAllLoaded();
            return;
          }
        }
        await PendingCloudDeletes.flush(
          _syncService,
          userId,
          hasCurrentSession: () => _hasSession(userId, epoch),
        );
        if (!_hasSession(userId, epoch)) return;
        await _syncPendingWallets(userId, epoch);
        if (!_hasSession(userId, epoch)) return;
        await _syncPendingTransactions(userId, epoch);
        if (!_hasSession(userId, epoch)) return;
        await _syncPendingBudgets(userId, epoch);
        if (!_hasSession(userId, epoch)) return;
        await _syncPendingReconciliations(userId, epoch);
        if (!_hasSession(userId, epoch)) return;
        await _syncPendingCategories(userId, epoch);
        if (!_hasSession(userId, epoch)) return;
        await _syncPendingLiabilities(userId, epoch);
        if (_hasSession(userId, epoch)) await _accountSettings.push();
      }
    } catch (e) {
      'syncAll failed: $e'.Log('FinancialDataSyncService');
    } finally {
      pendingCount.value = _countPending();
    }
  }

  Future<void> _syncEntity<T>({
    required String userId,
    required int epoch,
    required T model,
    required Future<String?> Function(T) syncFn,
    required Box<dynamic> box,
    required T Function(T, String) updateFn,
  }) async {
    final key = _getLocalId(model);
    if (!_hasSession(userId, epoch) || key == null) return;
    try {
      final remoteId = await syncFn(model);
      if (remoteId == null || !_hasSession(userId, epoch)) return;
      await UploadWriteBack.save<T>(
        box,
        key,
        model,
        mark: (current) => updateFn(current, remoteId),
        keepPending: (marked) => _withSyncStatus(marked, SyncStatus.pending),
      );
    } catch (e) {
      // Don't log expected authentication errors during logout
      if (e.toString().contains('User not authenticated')) return;
      'Sync failed for entity: $e'.Log('FinancialDataSyncService');
      // Persisted, or the record stays `pending` forever and blocks sign-out.
      // A version changed meanwhile stays as it is.
      if (_hasSession(userId, epoch) && identical(box.get(key), model)) {
        await box.put(key, _withSyncStatus(model, SyncStatus.failed));
      }
    }
  }

  String? _getLocalId<T>(T model) {
    if (model is WalletHiveModel) return model.id;
    if (model is TransactionModel) return model.id;
    if (model is BudgetLimitModel) return model.id;
    if (model is ReconciliationModel) return model.id;
    if (model is CategoryModel) return model.id;
    if (model is LiabilityModel) return model.id;
    return null;
  }

  /// Returns [model] with its sync status replaced: `failed` for an upload
  /// that threw, `pending` for a record changed while it was uploading.
  ///
  /// No `errorMessage` is persisted (the Hive models have no field for it);
  /// the error is logged instead.
  T _withSyncStatus<T>(T model, SyncStatus status) {
    if (model is WalletHiveModel) {
      return model.copyWithSyncMetadata(
            model.syncMetadata.copyWith(status: status),
          )
          as T;
    }
    if (model is TransactionModel) {
      return model.copyWithSyncMetadata(
            model.syncMetadata.copyWith(status: status),
          )
          as T;
    }
    if (model is BudgetLimitModel) {
      return model.copyWithSyncMetadata(
            model.syncMetadata.copyWith(status: status),
          )
          as T;
    }
    if (model is ReconciliationModel) {
      return model.copyWithSyncMetadata(
            model.syncMetadata.copyWith(status: status),
          )
          as T;
    }
    if (model is CategoryModel) {
      return model.copyWithSyncMetadata(
            model.syncMetadata.copyWith(status: status),
          )
          as T;
    }
    if (model is LiabilityModel) {
      return model.copyWithSyncMetadata(
            model.syncMetadata.copyWith(status: status),
          )
          as T;
    }
    return model;
  }

  DateTime? _getLastModifiedAt<T>(T model) {
    if (model is WalletHiveModel) return model.lastModifiedAt;
    if (model is TransactionModel) return model.lastModifiedAt;
    if (model is BudgetLimitModel) return model.lastModifiedAt;
    if (model is ReconciliationModel) return model.lastModifiedAt;
    if (model is CategoryModel) return model.lastModifiedAt;
    if (model is LiabilityModel) return model.lastModifiedAt;
    return null;
  }
}
