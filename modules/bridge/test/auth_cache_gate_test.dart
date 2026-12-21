import 'dart:async';

import 'package:bridge/src/coordinators/auth_coordinator_impl.dart';
import 'package:domain_features/features/firestore/financial_data_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sync implements FinancialDataSyncService {
  final ready = Completer<void>();
  int calls = 0;
  @override
  Future<void> prepareForLogin() {
    calls++;
    return ready.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'login waits for cleanup and failed cleanup stays on the current page',
    (tester) async {
      final sync = _Sync();
      final coordinator = AuthCoordinatorImpl(sync);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () => coordinator.navigateToLogin(context),
                  child: const Text('Login'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pump();
      expect(sync.calls, 1);
      expect(find.byType(SnackBar), findsNothing);
      sync.ready.completeError(StateError('cleanup failed'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
