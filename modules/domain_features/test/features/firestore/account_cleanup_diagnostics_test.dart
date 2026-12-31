import 'dart:async';

import 'package:domain_features/core/data/sync/account_cleanup_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'recording_cleanup_reporter.dart';

void main() {
  test('successful steps record timing and no nonfatal errors', () async {
    final reporter = RecordingCleanupReporter();
    final diagnostics = AccountCleanupDiagnostics(reporter);
    await diagnostics.runStep('sign_out', () async {});
    await Future<void>.delayed(Duration.zero);
    expect(reporter.breadcrumbs.first, contains('step=sign_out started'));
    expect(
      reporter.breadcrumbs.last,
      matches(r'step=sign_out completed elapsed_ms=\d+'),
    );
    expect(reporter.errors, isEmpty);
  });

  test(
    'failure keeps original stack and result without sending private text',
    () async {
      final reporter = RecordingCleanupReporter();
      final diagnostics = AccountCleanupDiagnostics(reporter);
      final original = StateError(
        'email=private@example.com amount=987654 token=secret',
      );
      final stack = StackTrace.fromString('cleanup_boundary.dart:42');
      await expectLater(
        diagnostics.runStep('clear_persistence', () async {
          Error.throwWithStackTrace(original, stack);
        }),
        throwsA(same(original)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(reporter.errors, hasLength(1));
      final report = reporter.errors.single;
      expect(report.reason, 'account_cleanup.failed.clear_persistence');
      expect(report.stack.toString(), stack.toString());
      expect(report.fatal, isFalse);
      final text = '${report.error} ${reporter.breadcrumbs.join(' ')}';
      for (final privateText in ['private@example.com', '987654', 'secret']) {
        expect(text, isNot(contains(privateText)));
      }
    },
  );

  for (final failure in ['sync', 'async', 'stall']) {
    test(
      'reporter $failure cannot block success or mask the original failure',
      () async {
        final reporter = RecordingCleanupReporter()
          ..hasSynchronousFailure = failure == 'sync'
          ..hasAsynchronousFailure = failure == 'async'
          ..hasStalled = failure == 'stall';
        final diagnostics = AccountCleanupDiagnostics(reporter);
        await diagnostics
            .runStep('sign_out', () async {})
            .timeout(const Duration(seconds: 1));
        final original = StateError('local failure');
        await expectLater(
          diagnostics
              .runStep('terminate', () async => throw original)
              .timeout(const Duration(seconds: 1)),
          throwsA(same(original)),
        );
        await Future<void>.delayed(Duration.zero);
      },
    );
  }

  testWidgets(
    'slow step reports once without completing or retrying the action',
    (tester) async {
      final reporter = RecordingCleanupReporter();
      final diagnostics = AccountCleanupDiagnostics(reporter);
      final gate = Completer<void>();
      var hasCompleted = false;
      var calls = 0;
      final work = diagnostics
          .runStep('terminate', () {
            calls++;
            return gate.future;
          })
          .then((_) => hasCompleted = true);
      await tester.pump(const Duration(seconds: 44));
      expect(reporter.errors, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(reporter.errors.single.reason, 'account_cleanup.slow.terminate');
      expect(reporter.errors.single.fatal, isFalse);
      expect(hasCompleted, isFalse);
      await tester.pump(const Duration(seconds: 90));
      expect(reporter.errors, hasLength(1));
      expect(calls, 1);
      gate.complete();
      await tester.pump();
      await work;
      expect(hasCompleted, isTrue);
    },
  );

  testWidgets('completed steps cancel their slow timer', (tester) async {
    final reporter = RecordingCleanupReporter();
    final diagnostics = AccountCleanupDiagnostics(reporter);
    await diagnostics.runStep('sign_out', () async {});
    await tester.pump(const Duration(minutes: 1));
    expect(reporter.errors, isEmpty);
  });
}
