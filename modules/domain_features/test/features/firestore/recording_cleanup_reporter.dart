import 'dart:async';

import 'package:cc_sdk/export_cc_sdk.dart';

class RecordingCleanupReporter implements CcCrashReporter {
  final breadcrumbs = <String>[];
  final errors =
      <({Object error, StackTrace? stack, String reason, bool fatal})>[];
  bool hasSynchronousFailure = false;
  bool hasAsynchronousFailure = false;
  bool hasStalled = false;

  Future<void> _result() {
    if (hasSynchronousFailure) throw StateError('Reporter unavailable');
    if (hasAsynchronousFailure)
      return Future.error(StateError('Reporter failed'));
    if (hasStalled) return Completer<void>().future;
    return Future.value();
  }

  @override
  Future<void> log(String message) {
    breadcrumbs.add(message);
    return _result();
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
    bool fatal = false,
  }) {
    errors.add((error: error, stack: stackTrace, reason: reason, fatal: fatal));
    return _result();
  }
}
