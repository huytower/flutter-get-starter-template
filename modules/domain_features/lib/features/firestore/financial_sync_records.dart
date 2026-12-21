part of 'financial_data_sync_service.dart';

extension _FinancialSyncRecords on FinancialDataSyncService {
  Future<void> _syncPendingWallets(String userId, int epoch) async {
    if (!Hive.isBoxOpen(PrjHiveBox.WALLET_BOX_NAME)) return;
    Box<WalletHiveModel> box;
    try {
      box = Hive.box<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    for (final model in box.values) {
      if (!_hasSession(userId, epoch)) return;
      final status = model.syncMetadata.status;
      if (status == SyncStatus.pending || status == SyncStatus.failed) {
        await _syncEntity<WalletHiveModel>(
          userId: userId,
          epoch: epoch,
          model: model,
          syncFn: _walletSync.syncWallet,
          box: box,
          updateFn: (m, remoteId) => m.copyWithSyncMetadata(
            m.syncMetadata.copyWith(
              remoteId: remoteId,
              status: SyncStatus.synced,
              lastSyncedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _syncPendingTransactions(String userId, int epoch) async {
    if (!Hive.isBoxOpen(PrjHiveBox.TRANSACTION_BOX_NAME)) return;
    Box<TransactionModel> box;
    try {
      box = Hive.box<TransactionModel>(PrjHiveBox.TRANSACTION_BOX_NAME);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    var hasAppliedCloudWinner = false;
    final processedGroups = <String>{};
    for (final model in box.values.toList()) {
      if (!_hasSession(userId, epoch)) return;
      final key = model.id;
      final status = model.syncMetadata.status;
      if (key == null ||
          (status != SyncStatus.pending && status != SyncStatus.failed) ||
          !identical(box.get(key), model)) {
        continue;
      }

      final groupId = model.transferId;
      if (groupId != null && groupId.isNotEmpty) {
        if (!processedGroups.add(groupId)) continue;
        final group = box.values
            .where((record) => record.transferId == groupId)
            .toList();
        if (group.length != 2) continue;
        try {
          final results = await _transactionSync.syncTransactions(
            group,
            userId: userId,
          );
          if (!_hasSession(userId, epoch)) return;
          if (group.any((record) => !identical(box.get(record.id), record)))
            continue;
          await box.putAll({
            for (final record in group)
              record.id!:
                  results[record.id]!.cloudWinner ??
                  record.copyWithSyncMetadata(
                    record.syncMetadata.copyWith(
                      remoteId: results[record.id]!.remoteId,
                      status: SyncStatus.synced,
                      lastSyncedAt: DateTime.now(),
                    ),
                  ),
          });
          hasAppliedCloudWinner = true;
        } catch (error) {
          'Transaction group sync deferred: $error'.Log(
            'FinancialDataSyncService',
          );
        }
        continue;
      }
      try {
        final result = await _transactionSync.syncTransaction(
          model,
          userId: userId,
          localId: key,
        );
        if (!_hasSession(userId, epoch)) return;
        final cloudWinner = result.cloudWinner;
        if (cloudWinner != null && identical(box.get(key), model)) {
          await box.put(key, cloudWinner);
          hasAppliedCloudWinner = true;
        } else {
          await UploadWriteBack.save(
            box,
            key,
            model,
            mark: (current) => current.copyWithSyncMetadata(
              current.syncMetadata.copyWith(
                remoteId: result.remoteId,
                status: SyncStatus.synced,
                lastSyncedAt: DateTime.now(),
              ),
            ),
            keepPending: (marked) =>
                _withSyncStatus(marked, SyncStatus.pending),
          );
        }
      } catch (e) {
        'Transaction sync failed: $e'.Log('FinancialDataSyncService');
        if (_hasSession(userId, epoch) && identical(box.get(key), model)) {
          await box.put(key, _withSyncStatus(model, SyncStatus.failed));
        }
      }
    }
    if (hasAppliedCloudWinner && _hasSession(userId, epoch)) {
      await _refresh.refreshAllLoaded();
    }
  }

  Future<void> _syncPendingBudgets(String userId, int epoch) async {
    if (!Hive.isBoxOpen(PrjHiveBox.BUDGET_BOX_NAME)) return;
    Box<BudgetLimitModel> box;
    try {
      box = Hive.box<BudgetLimitModel>(PrjHiveBox.BUDGET_BOX_NAME);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    for (final model in box.values) {
      if (!_hasSession(userId, epoch)) return;
      final status = model.syncMetadata.status;
      if (status == SyncStatus.pending || status == SyncStatus.failed) {
        await _syncEntity<BudgetLimitModel>(
          userId: userId,
          epoch: epoch,
          model: model,
          syncFn: _budgetSync.syncBudget,
          box: box,
          updateFn: (m, remoteId) => m.copyWithSyncMetadata(
            m.syncMetadata.copyWith(
              remoteId: remoteId,
              status: SyncStatus.synced,
              lastSyncedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _syncPendingReconciliations(String userId, int epoch) async {
    if (!Hive.isBoxOpen(PrjHiveBox.RECONCILIATION_BOX_NAME)) return;
    Box<ReconciliationModel> box;
    try {
      box = Hive.box<ReconciliationModel>(PrjHiveBox.RECONCILIATION_BOX_NAME);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    for (final model in box.values) {
      if (!_hasSession(userId, epoch)) return;
      final status = model.syncMetadata.status;
      if (status == SyncStatus.pending || status == SyncStatus.failed) {
        await _syncEntity<ReconciliationModel>(
          userId: userId,
          epoch: epoch,
          model: model,
          syncFn: _reconciliationSync.syncReconciliation,
          box: box,
          updateFn: (m, remoteId) => m.copyWithSyncMetadata(
            m.syncMetadata.copyWith(
              remoteId: remoteId,
              status: SyncStatus.synced,
              lastSyncedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _syncPendingCategories(String userId, int epoch) async {
    if (!Hive.isBoxOpen(PrjHiveBox.CATEGORY_BOX_NAME)) return;
    Box<CategoryModel> box;
    try {
      box = Hive.box<CategoryModel>(PrjHiveBox.CATEGORY_BOX_NAME);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    for (final model in box.values) {
      if (!_hasSession(userId, epoch)) return;
      final status = model.syncMetadata.status;
      if (status == SyncStatus.pending || status == SyncStatus.failed) {
        await _syncEntity<CategoryModel>(
          userId: userId,
          epoch: epoch,
          model: model,
          syncFn: _categorySync.syncCategory,
          box: box,
          updateFn: (m, remoteId) => m.copyWithSyncMetadata(
            m.syncMetadata.copyWith(
              remoteId: remoteId,
              status: SyncStatus.synced,
              lastSyncedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
  }

  Future<void> _syncPendingLiabilities(String userId, int epoch) async {
    if (!Hive.isBoxOpen(PrjHiveBox.LIABILITY_BOX_NAME)) return;
    Box<LiabilityModel> box;
    try {
      box = Hive.box<LiabilityModel>(PrjHiveBox.LIABILITY_BOX_NAME);
    } on HiveError catch (e) {
      if (e.message.contains('already open')) return;
      rethrow;
    }
    for (final model in box.values) {
      if (!_hasSession(userId, epoch)) return;
      final status = model.syncMetadata.status;
      if (status == SyncStatus.pending || status == SyncStatus.failed) {
        await _syncEntity<LiabilityModel>(
          userId: userId,
          epoch: epoch,
          model: model,
          syncFn: _liabilitySync.syncLiability,
          box: box,
          updateFn: (m, remoteId) => m.copyWithSyncMetadata(
            m.syncMetadata.copyWith(
              remoteId: remoteId,
              status: SyncStatus.synced,
              lastSyncedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
  }
}
