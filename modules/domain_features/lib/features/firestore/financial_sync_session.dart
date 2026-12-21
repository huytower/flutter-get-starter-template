part of 'financial_data_sync_service.dart';

extension _FinancialSyncSession on FinancialDataSyncService {
  /// Starts watching connectivity in the background and seeds the initial
  /// [pendingCount]. Call once at app boot (mirrors `NotificationService
  /// .ensureInitialized()`); safe to call more than once.
  void _startWatching() {
    _connectivitySubscription ??= _connection.onStatusChange.listen((status) {
      final online = status == InternetStatus.connected;
      hasOnline.value = online;
      if (online && pendingCount.value > 0) {
        unawaited(syncAll());
      }
    });
    _sessionSubscription ??= _session.userStream.listen((user) {
      unawaited(
        _handleSessionChange(user).catchError((Object error) {
          'Account transition failed; synchronization remains paused'.Log(
            'FinancialDataSyncService',
          );
        }),
      );
    });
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
        .catchError((Object error) {
          'Previous account transition failed: $error'.Log(
            'FinancialDataSyncService',
          );
        })
        .then((_) => task());
    return _accountTransition!;
  }

  /// Invalidates work from the previous session before changing local ownership.
  Future<void> _handleSessionChange(CcUserEntity? user) {
    final nextUserId = user?.id;
    if (nextUserId == null && _observedUserId == null) return Future.value();
    if (nextUserId == _observedUserId) return Future.value();

    _hasPushesPaused = true;
    final previousUserId = _observedUserId;
    if (previousUserId != null) _syncService.stopUser(previousUserId);
    _cancelOperations();
    final epoch = _sessionEpoch;
    return _enqueueTransition(() async {
      if (epoch != _sessionEpoch) return;
      if (nextUserId == null) {
        // Ended sessions never retain the previous owner on this device.
        await _syncService.clearLocalPersistence();
        _observedUserId = null;
        await _resetAfterLogout();
        return;
      }

      if (_observedUserId != null && _observedUserId != nextUserId) {
        await _clearFinancialCache();
      }
      await _syncService.recoverLocalPersistence();
      final previousOwner = PrjAppStorage.instance.financialDataOwnerId;
      await _ensureCacheOwner(nextUserId);
      if (epoch != _sessionEpoch || _userId != nextUserId) return;
      _syncService.allowUser(_userId!);
      _hasPushesPaused = false;
      _observedUserId = nextUserId;
      // A returning account may have local writes that were made while the
      // auth stream was unavailable. Push those records before pulling so a
      // stale cloud snapshot cannot win the merge.
      if (previousOwner == nextUserId) {
        if (!await _waitForSession(syncAll(), nextUserId, epoch)) return;
      }
      // Settings first: the book currency must match before records arrive.
      if (!await _waitForSession(
        _accountSettings.adoptAccount(),
        nextUserId,
        epoch,
      ))
        return;
      // `pullFromFirestore()` refreshes the loaded controllers itself once the
      // merge completes, so the UI is updated from the post-pull Hive state.
      await _waitForSession(pullFromFirestore(), nextUserId, epoch);
    });
  }

  /// Completes the authenticated account handshake in a deterministic order.
  ///
  /// Guest-owned records are discarded by [_ensureCacheOwner] and are never
  /// uploaded. Records already owned by this Firebase UID are pushed first,
  /// then the cloud state is merged into Hive.
  Future<void> _syncAuthenticatedData() {
    return _enqueueTransition(() async {
      final userId = _userId;
      final epoch = _sessionEpoch;
      if (userId == null) return;

      _hasPushesPaused = true;
      await _syncService.recoverLocalPersistence();
      final previousOwner = PrjAppStorage.instance.financialDataOwnerId;
      await _ensureCacheOwner(userId);
      if (epoch != _sessionEpoch || _userId != userId) return;
      _syncService.allowUser(_userId!);
      _hasPushesPaused = false;
      _observedUserId = userId;
      if (previousOwner == userId) {
        if (!await _waitForSession(syncAll(), userId, epoch)) return;
      }
      if (!await _waitForSession(
        _accountSettings.adoptAccount(),
        userId,
        epoch,
      ))
        return;
      await _waitForSession(pullFromFirestore(), userId, epoch);
    });
  }

  Future<void> _ensureCacheOwner(String userId) async {
    final previousOwner = PrjAppStorage.instance.financialDataOwnerId;
    if (previousOwner != userId) {
      // `previousOwner == null` after a logout means the cache now holds the
      // guest account's own records. They have no cloud destination yet, so
      // they cannot be adopted by [userId] — they are cleared and the pull
      // repopulates from Firestore. Log loudly rather than letting a guest's
      // work disappear with no trace.
      await _syncService.clearLocalPersistence();
      await _clearFinancialCache();
    }
    PrjAppStorage.instance.financialDataOwnerId = userId;
    await PrjAppStorage.instance.save();
  }
}
