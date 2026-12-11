import 'package:get/get.dart';

import 'quick_entry_session.dart';

/// Keeps the navigation bar off screen while a [QuickEntrySession] listens or
/// parses (the words and the result are what the user is looking at), and
/// lets it back when both end. Owned by the session.
class QuickEntryNavigationBarHold {
  QuickEntryNavigationBarHold(this._session);

  final QuickEntrySession _session;
  List<Worker> _workers = const [];

  void start() {
    _workers = [
      ever(_session.hasListeningQuickEntry, (_) => _sync()),
      ever(_session.hasParsingQuickEntry, (_) => _sync()),
    ];
  }

  void _sync() {
    final hasBusy =
        _session.hasListeningQuickEntry.value ||
        _session.hasParsingQuickEntry.value;
    final bar = _session.handler.navigationBar;
    if (hasBusy && !_session.hasQuickEntryDisposed) {
      bar.holdHidden(_session);
    } else {
      bar.release(_session);
    }
  }

  void dispose() {
    for (final worker in _workers) {
      worker.dispose();
    }
    _session.handler.navigationBar.release(_session);
  }
}
