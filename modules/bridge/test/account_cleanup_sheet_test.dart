import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:bridge/src/widgets/account_cleanup_art.dart';
import 'package:bridge/src/widgets/account_cleanup_gate.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../domain_features/test/adaptive/adaptive_test_devices.dart';

void main() {
  setUp(
    () => Localization.load(
      const Locale('vi'),
      translations: Translations(CodegenLoader.mapLocales['vi']!),
    ),
  );

  for (final window in CcReferenceWindows.all) {
    for (final style in AppStyle.values) {
      testWidgets(
        'cleanup sheet stays usable on ${window.name} ${style.name}',
        (tester) async {
          setTestDevice(tester, window);
          final stage = ValueNotifier(AccountCleanupStage.idle);
          await tester.pumpWidget(
            MaterialApp(
              theme: style == AppStyle.pop
                  ? createDarkTheme(style)
                  : createLightTheme(style),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(
                    style == AppStyle.pop ? 1.6 : 1,
                  ),
                ),
                child: child!,
              ),
              home: Scaffold(
                body: AccountCleanupGate(
                  progress: stage,
                  recover: () async {},
                  retry: () async {},
                  child: const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Profile'),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          stage.value = AccountCleanupStage.localData;
          await tester.pump();
          expect(
            find.byKey(const ValueKey('account_cleanup_barrier')),
            findsOneWidget,
          );
          expect(
            tester
                .widget<ElevatedButton>(find.byType(ElevatedButton))
                .onPressed,
            isNull,
          );
          final buttonRect = tester.getRect(find.byType(ElevatedButton));
          expect(
            buttonRect.bottom,
            lessThanOrEqualTo(window.size.height - window.padding.bottom),
          );
          stage.value = AccountCleanupStage.persistence;
          await tester.pump(const Duration(seconds: 15));
          expect(tester.takeException(), isNull);
          stage.value = AccountCleanupStage.signingOut;
          await tester.pump();
          stage.value = AccountCleanupStage.idle;
          await tester.pump();
          expect(
            tester
                .widget<ElevatedButton>(find.byType(ElevatedButton))
                .onPressed,
            isNotNull,
          );
          await tester.tap(find.byType(ElevatedButton));
          await tester.pump();
          expect(
            find.byKey(const ValueKey('account_cleanup_barrier')),
            findsNothing,
          );
          expect(find.text('Profile'), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
          stage.dispose();
        },
      );
    }
  }

  testWidgets('fold hinge is avoided and reduced motion stops the Lottie', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.foldInner);
    final stage = ValueNotifier(AccountCleanupStage.idle);
    await tester.pumpWidget(
      MaterialApp(
        theme: createLightTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            displayFeatures: [
              const DisplayFeature(
                bounds: Rect.fromLTWH(330, 0, 12, 841),
                type: DisplayFeatureType.hinge,
                state: DisplayFeatureState.postureFlat,
              ),
            ],
          ),
          child: child!,
        ),
        home: Scaffold(
          body: AccountCleanupGate(
            progress: stage,
            recover: () async {},
            retry: () async {},
            child: const Text('Profile'),
          ),
        ),
      ),
    );
    await tester.pump();
    stage.value = AccountCleanupStage.persistence;
    await tester.pump();
    expect(
      tester.getRect(find.byType(ElevatedButton)).right,
      lessThanOrEqualTo(330),
    );
    expect(find.byType(AccountCleanupArt), findsOneWidget);
    final animation = tester.widget<LottieBuilder>(find.byType(LottieBuilder));
    expect(animation.controller!.value, 0);
    expect((animation.controller! as AnimationController).isAnimating, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    stage.dispose();
  });

  testWidgets(
    'a stalled native cleanup keeps Close disabled and cannot be dismissed',
    (tester) async {
      final stage = ValueNotifier(AccountCleanupStage.idle);
      await tester.pumpWidget(
        MaterialApp(
          theme: createLightTheme(),
          home: Scaffold(
            body: AccountCleanupGate(
              progress: stage,
              recover: () async {},
              retry: () async {},
              child: const Text('Profile'),
            ),
          ),
        ),
      );
      await tester.pump();
      stage.value = AccountCleanupStage.stopping;
      await tester.pump(const Duration(seconds: 46));
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
      final barrier = tester.widget<ModalBarrier>(
        find.byKey(const ValueKey('account_cleanup_barrier')),
      );
      expect(barrier.dismissible, isFalse);
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('account_cleanup_barrier')),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      stage.dispose();
    },
  );
}
