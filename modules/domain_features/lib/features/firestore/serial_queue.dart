import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;

/// Runs tasks one after another, so a cache clear can never interleave with a
/// sign-in transition (a wipe landing between another user's pull and the
/// owner bookkeeping that follows it). A failing task is logged, not rethrown.
class SerialQueue {
  Future<void>? _last;

  Future<void> enqueue(Future<void> Function() task) {
    _last = (_last ?? Future.value()).then((_) => task()).catchError((error) {
      'Account transition failed: $error'.Log('FinancialDataSyncService');
    });
    return _last!;
  }
}
