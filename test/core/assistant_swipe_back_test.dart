import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:domain_features/core/navigation/domain_router.gr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/core/navigation/config/auto_route/app_router.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('Assistant supports edge swipe back on $platform', (
      tester,
    ) async {
      final assistant = AppRouter().routes.firstWhere(
        (route) => route.name == FinancialAssistantRoute.name,
      );
      final router = RootStackRouter.build(
        routes: [
          AutoRoute(
            initial: true,
            page: PageInfo(
              'Home',
              builder: (_) => const Scaffold(body: Text('Home')),
            ),
          ),
          assistant.copyWith(
            page: PageInfo(
              FinancialAssistantRoute.name,
              builder: (_) => CcAssistantPage(
                title: 'Assistant',
                intro: 'Swipe to leave',
                speech: _UnusedSpeech(),
                state: const CcAssistantViewState(),
                onSend: (_, _) async => true,
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: ThemeData(platform: platform),
          routerConfig: router.config(),
        ),
      );
      await tester.pumpAndSettle();
      unawaited(router.push<void>(const FinancialAssistantRoute()));
      await tester.pumpAndSettle();
      expect(find.text('Swipe to leave'), findsOneWidget);
      await tester.timedDragFrom(
        const Offset(2, 250),
        const Offset(600, 0),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(router.stack.length, 1);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Swipe to leave'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

class _UnusedSpeech implements CcSpeechRecognizer {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
