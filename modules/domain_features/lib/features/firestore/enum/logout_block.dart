/// Why sign-out is currently unavailable.
enum LogoutBlock {
  /// No connectivity, so pending records could not be uploaded.
  offline,

  /// Local records have not reached the cloud yet.
  pendingSync;

  /// The block for the given state, or null when sign-out is allowed. With no
  /// session there is nothing to lose, so nothing blocks.
  static LogoutBlock? evaluate({
    required bool hasAuthenticated,
    required bool online,
    required int pending,
  }) {
    if (!hasAuthenticated) return null;
    if (!online) return LogoutBlock.offline;
    return pending > 0 ? LogoutBlock.pendingSync : null;
  }
}
