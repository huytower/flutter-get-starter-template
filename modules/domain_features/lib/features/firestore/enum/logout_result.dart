/// Outcome of [FinancialDataSyncService.logoutSafely].
enum LogoutResult {
  /// Signed out after discarding local data and clearing SDK persistence.
  success,

  /// Local cleanup failed. Retry before switching accounts.
  cleanupFailed,

  /// Device is offline — refusing so unsynced records are never abandoned.
  offline,

  /// Records remain unsynced after a sync attempt — refusing so the user
  /// stays signed in and can retry or discard.
  pendingSync,
}
