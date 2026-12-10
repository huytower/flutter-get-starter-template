/// Collapses a burst of push requests into at most one extra pass.
///
/// Repositories ask for a push fire-and-forget after each local write, so one
/// user gesture can request it many times in a row. The first caller starts a
/// run and every caller arriving while it is in flight shares that same
/// future. If requests landed during the run, one more pass follows, so
/// records written after their collection was scanned are not missed.
class PushCoalescer {
  bool _inFlight = false;
  bool _queued = false;
  bool _hasPaused = false;
  Future<void>? _loop;

  Future<void> request(Future<void> Function() run) {
    if (_hasPaused) return Future<void>.value();
    if (_inFlight) {
      _queued = true;
      return _loop ?? Future<void>.value();
    }
    return _loop = _drain(run);
  }

  /// Stops new runs and waits for the one in flight (account deletion).
  Future<void> pause() async {
    _hasPaused = true;
    await _loop;
  }

  void resume() => _hasPaused = false;

  Future<void> _drain(Future<void> Function() run) async {
    _inFlight = true;
    try {
      do {
        _queued = false;
        await run();
      } while (_queued);
    } finally {
      _inFlight = false;
      _loop = null;
    }
  }
}
