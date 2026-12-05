import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/ticket/seam_ticket_section.dart';
import 'package:domain_features/features/guideline/presentation/widgets/guideline_badge_view.dart';
import 'package:domain_features/features/guideline/presentation/widgets/guideline_hint_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../adaptive/adaptive_test_devices.dart';

void main() {
  Future<void> pumpSection(
    WidgetTester tester, {
    required ValueNotifier<bool> hidden,
    CcReferenceWindow window = CcReferenceWindows.phone,
    Widget hero = const CcSectionEmptyState(
      message: 'No budgets yet.',
      verticalPadding: 12,
      horizontalPadding: CcPaddingParams.SPACE_LG,
    ),
    Widget body = const SizedBox.shrink(),
  }) async {
    setTestDevice(tester, window);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ValueListenableBuilder<bool>(
              valueListenable: hidden,
              builder: (context, isHidden, _) {
                return SeamTicketSection(
                  hero: hero,
                  body: body,
                  title: 'Budgets this month',
                  actions: const SizedBox.shrink(),
                  badge: GuidelineBadgeView(
                    size: context.respDim(6),
                    label: 'Define your minimum monthly living expenses',
                    labelAbove: false,
                    growRight: false,
                    hasDescriptionHidden: isHidden,
                    onTap: () => hidden.value = true,
                    onLabelTap: () => hidden.value = true,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('tapping close icon on hint bubble dismisses it when body is empty', (
    tester,
  ) async {
    final hidden = ValueNotifier<bool>(false);
    addTearDown(hidden.dispose);

    await pumpSection(tester, hidden: hidden);

    expect(find.byType(GuidelineHintBubble), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_outlined));
    await tester.pump();

    expect(hidden.value, isTrue);
    expect(find.byType(GuidelineHintBubble), findsNothing);
  });

  testWidgets('tapping badge dot dismisses hint bubble when body is empty', (
    tester,
  ) async {
    final hidden = ValueNotifier<bool>(false);
    addTearDown(hidden.dispose);

    await pumpSection(tester, hidden: hidden);

    expect(find.byType(GuidelineHintBubble), findsOneWidget);

    await tester.tap(find.byType(ScaleTransition).first);
    await tester.pump();

    expect(hidden.value, isTrue);
    expect(find.byType(GuidelineHintBubble), findsNothing);
  });

  testWidgets('hint bubble is hit-testable across reference windows', (
    tester,
  ) async {
    for (final window in [
      CcReferenceWindows.phone,
      CcReferenceWindows.flipCover,
      CcReferenceWindows.iPad13,
    ]) {
      final hidden = ValueNotifier<bool>(false);
      await pumpSection(tester, hidden: hidden, window: window);

      expect(find.byType(GuidelineHintBubble), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_outlined));
      await tester.pump();

      expect(hidden.value, isTrue);
      expect(find.byType(GuidelineHintBubble), findsNothing);
      hidden.dispose();
    }
  });

  testWidgets('top-anchored ticket (empty hero) keeps badge and bubble tappable', (
    tester,
  ) async {
    final hidden = ValueNotifier<bool>(false);
    addTearDown(hidden.dispose);

    await pumpSection(
      tester,
      hidden: hidden,
      hero: const SizedBox.shrink(),
      body: const Padding(
        padding: EdgeInsets.only(top: 16),
        child: SizedBox(height: 110),
      ),
    );

    expect(find.byType(GuidelineHintBubble), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_outlined));
    await tester.pump();

    expect(hidden.value, isTrue);
    expect(find.byType(GuidelineHintBubble), findsNothing);
  });
}
