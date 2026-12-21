part of 'financial_data_sync_service.dart';

extension _FinancialSyncPull on FinancialDataSyncService {
  Future<void> _runPull() async {
    final userId = _userId;
    if (userId == null) return;
    final epoch = _sessionEpoch;

    var hasSessionEnded = false;
    bool hasCurrentSession() => !hasSessionEnded && _hasSession(userId, epoch);
    final subscription = _session.userStream.listen((user) {
      if (user?.id != userId) hasSessionEnded = true;
    });

    try {
      if (!await _connection.hasInternetAccess) {
        return;
      }

      if (PrjEnv.enableFinancialCommands && _syncService.commandSync != null) {
        final hasHandled = await _syncService.commandSync!.synchronize(
          userId,
          hasCurrentSession,
        );
        if (hasHandled) {
          if (hasCurrentSession()) await _refresh.refreshAllLoaded();
          return;
        }
      }
      await _pullWallets(userId, hasCurrentSession);
      await _pullTransactions(userId, hasCurrentSession);
      await _pullBudgets(userId, hasCurrentSession);
      await _pullReconciliations(userId, hasCurrentSession);
      await _pullCategories(userId, hasCurrentSession);
      await _pullLiabilities(userId, hasCurrentSession);

      // The pull mutated the Hive boxes, so anything already rendered from
      // them is now stale. Refreshing here (rather than at each call site)
      // makes "UI always mirrors Hive after a pull" an invariant of the pull
      // itself — otherwise correctness depended on which caller remembered to
      // do it, and the bridge's `syncAuthenticatedData()` path silently left
      // the wallet/budget screens showing pre-pull data.
      if (hasCurrentSession()) await _refresh.refreshAllLoaded();
    } catch (e) {
      'pullFromFirestore failed: $e'.Log('FinancialDataSyncService');
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _pullWallets(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = await _openBox<WalletHiveModel>(PrjHiveBox.WALLET_BOX_NAME);
    if (box == null) return;
    await _pullAndMerge<WalletHiveModel>(
      userId: userId,
      hasCurrentSession: hasCurrentSession,
      collectionName: 'wallets',
      box: box,
      fromFirestore: WalletHiveModel.fromFirestoreData,
    );
  }

  Future<void> _pullTransactions(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = await _openBox<TransactionModel>(
      PrjHiveBox.TRANSACTION_BOX_NAME,
    );
    if (box == null) return;
    await _pullAndMerge<TransactionModel>(
      userId: userId,
      hasCurrentSession: hasCurrentSession,
      collectionName: 'transactions',
      box: box,
      fromFirestore: TransactionModel.fromFirestoreData,
    );
  }

  Future<void> _pullBudgets(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = await _openBox<BudgetLimitModel>(PrjHiveBox.BUDGET_BOX_NAME);
    if (box == null) return;
    await _pullAndMerge<BudgetLimitModel>(
      userId: userId,
      hasCurrentSession: hasCurrentSession,
      collectionName: 'budgets',
      box: box,
      fromFirestore: BudgetLimitModel.fromFirestoreData,
    );
  }

  Future<void> _pullReconciliations(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = await _openBox<ReconciliationModel>(
      PrjHiveBox.RECONCILIATION_BOX_NAME,
    );
    if (box == null) return;
    await _pullAndMerge<ReconciliationModel>(
      userId: userId,
      hasCurrentSession: hasCurrentSession,
      collectionName: 'reconciliations',
      box: box,
      fromFirestore: ReconciliationModel.fromFirestoreData,
    );
  }

  Future<void> _pullCategories(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = await _openBox<CategoryModel>(PrjHiveBox.CATEGORY_BOX_NAME);
    if (box == null) return;
    await _pullAndMerge<CategoryModel>(
      userId: userId,
      hasCurrentSession: hasCurrentSession,
      collectionName: 'categories',
      box: box,
      fromFirestore: CategoryModel.fromFirestoreData,
    );
  }

  Future<void> _pullLiabilities(
    String userId,
    bool Function() hasCurrentSession,
  ) async {
    if (!hasCurrentSession()) return;
    final box = await _openBox<LiabilityModel>(PrjHiveBox.LIABILITY_BOX_NAME);
    if (box == null) return;
    await _pullAndMerge<LiabilityModel>(
      userId: userId,
      hasCurrentSession: hasCurrentSession,
      collectionName: 'loans',
      box: box,
      fromFirestore: LiabilityModel.fromFirestoreData,
    );
  }

  Future<Box<T>?> _openBox<T>(String boxName) async {
    try {
      if (Hive.isBoxOpen(boxName)) {
        return Hive.box<T>(boxName);
      }
      return await PrjHiveOpener.openBox<T>(boxName);
    } catch (e) {
      'Failed to open box $boxName: $e'.Log('FinancialDataSyncService');
      return null;
    }
  }

  Future<void> _pullAndMerge<T>({
    required String userId,
    required bool Function() hasCurrentSession,
    required String collectionName,
    required Box<T> box,
    required T Function(Map<String, dynamic>, String) fromFirestore,
  }) async {
    if (!hasCurrentSession()) return;
    try {
      final remoteData = await _syncService.fetchFromFirestore(
        userId: userId,
        collectionName: collectionName,
      );

      for (final data in remoteData) {
        if (!hasCurrentSession()) return;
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

          final localModifiedAt = _getLastModifiedAt(existing);

          if (localModifiedAt == null ||
              (parsedRemote != null && parsedRemote.isAfter(localModifiedAt))) {
            final model = fromFirestore(data, localId);
            await box.put(localId, model);
          }
        }
      }
    } catch (e) {
      'Pull failed for $collectionName: $e'.Log('FinancialDataSyncService');
    }
  }
}
