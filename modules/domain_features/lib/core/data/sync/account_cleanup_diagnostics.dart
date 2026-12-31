import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:injectable/injectable.dart';

/// Technical breadcrumbs only: never send exception messages or account data.
@lazySingleton
class AccountCleanupDiagnostics {
  AccountCleanupDiagnostics(this._reporter);
  final CcCrashReporter _reporter;

  void event(String event) =>
      _dispatch(() => _reporter.log('[AccountCleanup] $event'));

  void interrupted() {
    event('unfinished cleanup detected; recovery requested');
    _dispatch(
      () => _reporter.recordError(
        StateError('Unfinished account cleanup detected'),
        StackTrace.current,
        reason: 'account_cleanup.interrupted',
      ),
    );
  }

  Future<void> runStep(String step, Future<void> Function() action) async {
    final watch = Stopwatch()..start();
    final stack = StackTrace.current;
    event('step=$step started');
    final timer = Timer(const Duration(seconds: 45), () {
      event('step=$step waiting elapsed_ms=${watch.elapsedMilliseconds}');
      _dispatch(
        () => _reporter.recordError(
          TimeoutException('Account cleanup step is still pending'),
          stack,
          reason: 'account_cleanup.slow.$step',
        ),
      );
    });
    try {
      await action();
      event('step=$step completed elapsed_ms=${watch.elapsedMilliseconds}');
    } catch (error, stackTrace) {
      event(
        'step=$step failed elapsed_ms=${watch.elapsedMilliseconds} type=${error.runtimeType}',
      );
      _dispatch(
        () => _reporter.recordError(
          StateError('Account cleanup failed (${error.runtimeType})'),
          stackTrace,
          reason: 'account_cleanup.failed.$step',
        ),
      );
      rethrow;
    } finally {
      timer.cancel();
      watch.stop();
    }
  }

  // Reporting must neither delay cleanup nor change its result, even if a
  // reporter throws synchronously, fails asynchronously, or never completes.
  void _dispatch(Future<void> Function() report) {
    unawaited(Future<void>.sync(report).catchError((Object _) {}));
  }
}
