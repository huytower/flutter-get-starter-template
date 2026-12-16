import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantLauncher;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final window in CcReferenceWindows.all) {
    testWidgets('navigation launcher clears page and tabs on ${window.name}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = window.size;
      tester.view.padding = FakeViewPadding(
        left: window.padding.left,
        top: window.padding.top,
        right: window.padding.right,
        bottom: window.padding.bottom,
      );
      addTearDown(tester.view.reset);
      final navigation = CcGlassNavigationController();
      addTearDown(navigation.dispose);
      var opened = 0;
      var selected = -1;
      var details = 0;
      double reserved = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: CcAdaptiveNavigationScaffold(
            // Exercise the bottom strip on every reference window, including
            // narrow covers and large system insets.
            railFrom: CcWindowSizeClass.extraLarge,
            currentIndex: 1,
            onSelect: (index) => selected = index,
            style: CcNavigationBarStyle.glass,
            glassLayout: CcGlassNavigationLayout.stacked,
            glassController: navigation,
            destinations: const [
              CcCurvedNavigationItem(
                inactiveIcon: Icons.pie_chart_outline,
                activeIcon: Icons.pie_chart,
                label: 'A',
              ),
              CcCurvedNavigationItem(
                inactiveIcon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long,
                label: 'B',
              ),
              CcCurvedNavigationItem(
                inactiveIcon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'C',
              ),
            ],
            navigationBuilder: (bar) => ListenableBuilder(
              listenable: navigation,
              builder: (context, _) => CcAssistantLauncher(
                hasNavigationOverlay: true,
                hasVisible: !navigation.hasHidden,
                label: 'Open Assistant',
                onOpen: () => opened++,
                child: bar,
              ),
            ),
            body: Builder(
              builder: (context) {
                reserved = MediaQuery.paddingOf(context).bottom;
                return SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: reserved),
                  child: SizedBox(
                    height: window.size.height,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: TextButton(
                        onPressed: () => details++,
                        child: const Text('More details'),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // A desktop uses a rail in production; this test focuses on the strip.
      final launcher = find.byType(FloatingActionButton);
      if (window.size.width >= 1600) {
        expect(launcher, findsNothing);
        return;
      }
      final bounds = tester.getRect(launcher);
      expect(bounds.top, greaterThanOrEqualTo(window.size.height - reserved));
      expect(bounds.left, greaterThanOrEqualTo(window.padding.left));
      expect(
        bounds.right,
        lessThanOrEqualTo(window.size.width - window.padding.right),
      );
      expect(bounds.width, greaterThanOrEqualTo(48));
      final profile = tester.getRect(find.text('C'));
      expect(profile.top, greaterThan(bounds.bottom));
      await tester.tap(launcher);
      expect(opened, 1);
      expect(selected, -1);
      expect(details, 0);
      await tester.tap(find.text('C'));
      expect(selected, 2);
      expect(opened, 1);

      await tester.ensureVisible(find.text('More details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('More details'));
      expect(details, 1);
      expect(opened, 1);
      navigation.hide();
      await tester.pumpAndSettle();
      expect(launcher, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
