import 'package:get/get.dart';

/// Keeps a "syncing" flag raised while any tracked task runs. It counts, so
/// overlapping operations cannot clear the flag while another is in flight.
class SyncActivityTracker {
  SyncActivityTracker(this._hasSyncing);

  final RxBool _hasSyncing;
  int _active = 0;

  Future<T> track<T>(Future<T> Function() task) async {
    _active++;
    _hasSyncing.value = true;
    try {
      return await task();
    } finally {
      _active--;
      _hasSyncing.value = _active > 0;
    }
  }
}
