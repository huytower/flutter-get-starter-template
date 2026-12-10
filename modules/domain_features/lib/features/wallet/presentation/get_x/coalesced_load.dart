/// Runs one load at a time. Calls made while a load runs share a single
/// follow-up load instead of starting their own, so several screens
/// refreshing after one save cost one extra load, not one each.
class CoalescedLoad {
  Future<void>? _loading;
  Future<void>? _followUp;

  /// Starts [load] now, or queues the shared follow-up. [load] is told whether
  /// it is that follow-up (which never shows a loading state or forces).
  Future<void> request(Future<void> Function(bool isFollowUp) load) {
    final running = _loading;
    if (running == null) return _start(load, isFollowUp: false);
    return _followUp ??= running.catchError((_) {}).then((_) {
      _followUp = null;
      return _start(load, isFollowUp: true);
    });
  }

  Future<void> _start(
    Future<void> Function(bool isFollowUp) load, {
    required bool isFollowUp,
  }) {
    final current = load(isFollowUp);
    _loading = current;
    return current.whenComplete(() {
      if (identical(_loading, current)) _loading = null;
    });
  }
}
