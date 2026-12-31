part of 'financial_data_sync_service.dart';

extension FinancialAccountCleanup on FinancialDataSyncService {
  ValueListenable<AccountCleanupStage> get cleanupProgress =>
      _syncService.cleanupStage;

  Future<void> recoverAccountCleanup({bool force = false}) {
    if (!force && !_syncService.hasPendingCleanup) return Future.value();
    _hasPushesPaused = true;
    final userId = _userId;
    if (userId != null) _syncService.stopUser(userId);
    _cancelOperations();
    return _enqueueTransition(_completeAccountCleanup);
  }

  Future<void> retryAccountCleanup() => recoverAccountCleanup(force: true);

  Future<void> _completeAccountCleanup() async {
    try {
      await _syncService.beginAccountCleanup();
      await _resetAfterLogout();
      await _syncService.clearLocalPersistence();
      _syncService.cleanupStage.value = AccountCleanupStage.signingOut;
      _observedUserId = null;
      await _syncService.trackCleanupStep('sign_out', _session.clearSession);
      await _syncService.completeAccountCleanup();
    } catch (_) {
      _syncService.cleanupStage.value = AccountCleanupStage.failed;
      rethrow;
    }
  }
}
