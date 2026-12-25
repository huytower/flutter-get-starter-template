import 'dart:async';

import 'package:app_config/export_app_config.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/main.dart' as app;

import '../modules/domain_features/test/adaptive/adaptive_test_devices.dart';

void main() {
  testWidgets('a launch failure shows safe text without internal details', (
    tester,
  ) async {
    await app.runBootstrap(() async {}, () async {
      throw StateError('secret path or token');
    });
    await tester.pump();
    expect(find.byType(CcErrorPage), findsOneWidget);
    final page = tester.widget<CcErrorPage>(find.byType(CcErrorPage));
    expect(page.message, isNot(contains('secret')));
    expect(page.onRetry, isNull);
  });

  testWidgets('retries storage only, coalesces taps, then launches once', (
    tester,
  ) async {
    var initializations = 0;
    var retries = 0;
    var launches = 0;
    final release = Completer<void>();
    final operation = app.runBootstrap(
      () async {
        initializations++;
        throw HiveEncryptionRecoveryException(
          'opaque',
          kind: HiveStorageFailureKind.temporarilyUnavailable,
        );
      },
      () async {
        launches++;
      },
      retryStorage: () async {
        retries++;
        await release.future;
      },
    );
    await tester.pump();
    final page = tester.widget<CcErrorPage>(find.byType(CcErrorPage));
    expect(page.onRetry, isNotNull);
    page.onRetry!();
    page.onRetry!();
    await tester.pump();
    expect(retries, 1);
    expect(
      tester.widget<CcErrorPage>(find.byType(CcErrorPage)).onRetry,
      isNull,
    );
    release.complete();
    await operation;
    expect(initializations, 1);
    expect(launches, 1);
  });

  testWidgets('missing key never offers a reset or retries storage', (
    tester,
  ) async {
    var retries = 0;
    await app.runBootstrap(
      () async => throw HiveEncryptionRecoveryException(
        'secret',
        kind: HiveStorageFailureKind.keyUnavailable,
      ),
      () async => fail('must not launch'),
      retryStorage: () async {
        retries++;
      },
    );
    await tester.pump();
    expect(
      tester.widget<CcErrorPage>(find.byType(CcErrorPage)).onRetry,
      isNull,
    );
    expect(retries, 0);
    expect(find.textContaining('secret'), findsNothing);
  });

  for (final window in CcReferenceWindows.all) {
    testWidgets('bootstrap recovery fits ${window.name}', (tester) async {
      setTestDevice(tester, window);
      final retry = Completer<void>();
      final operation = app.runBootstrap(
        () async => throw HiveEncryptionRecoveryException(
          'full',
          kind: HiveStorageFailureKind.noSpace,
        ),
        () async {},
        retryStorage: () => retry.future,
      );
      await tester.pump();
      expect(find.byType(CcErrorPage), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.widget<CcErrorPage>(find.byType(CcErrorPage)).onRetry!();
      retry.complete();
      await operation;
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
