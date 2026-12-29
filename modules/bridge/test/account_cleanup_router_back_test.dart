import 'package:bridge/src/widgets/account_cleanup_gate.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

class _Router extends RouterDelegate<Object> with ChangeNotifier {
  int pops = 0;
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
  @override
  Future<void> setNewRoutePath(Object configuration) async {}
  @override
  Future<bool> popRoute() async {
    pops++;
    return true;
  }
}

void main() {
  testWidgets(
    'the gate outside Router consumes system Back until explicit Close',
    (tester) async {
      final stage = ValueNotifier(AccountCleanupStage.idle);
      final router = _Router();
      final dispatcher = RootBackButtonDispatcher();
      await tester.pumpWidget(
        MaterialApp.router(
          theme: createLightTheme(),
          routerConfig: RouterConfig<Object>(
            routerDelegate: router,
            backButtonDispatcher: dispatcher,
          ),
          builder: (context, child) => AccountCleanupGate(
            progress: stage,
            recover: () async {},
            retry: () async {},
            child: child!,
          ),
        ),
      );
      await tester.pump();
      stage.value = AccountCleanupStage.persistence;
      await tester.pump();
      await tester.binding.handlePopRoute();
      expect(router.pops, 0);
      stage.value = AccountCleanupStage.signingOut;
      await tester.pump();
      stage.value = AccountCleanupStage.idle;
      await tester.pump();
      await tester.binding.handlePopRoute();
      expect(router.pops, 0);
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      await tester.binding.handlePopRoute();
      expect(router.pops, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      stage.dispose();
      router.dispose();
    },
  );
}
