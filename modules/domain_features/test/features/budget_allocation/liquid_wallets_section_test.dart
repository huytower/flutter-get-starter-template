import 'package:cc_sdk_ui/export_cc_sdk_ui.dart' show CcTicketLabel;
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/features/budget_allocation/presentation/widgets/liquid_wallets_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGuideline implements GuidelineProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const heroKey = Key('hero');

  testWidgets('the ticket lies on the seam under the banner, at the right', (
    tester,
  ) async {
    var adds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: LiquidWalletsSection(
                guideline: _FakeGuideline(),
                hero: const SizedBox(key: heroKey, height: 100),
                wallets: const [],
                onAddWallet: () => adds++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final hero = tester.getRect(find.byKey(heroKey));
    final ticket = tester.getRect(find.byType(CcTicketLabel));
    expect(ticket.top, lessThan(hero.bottom));
    expect(ticket.bottom, greaterThan(hero.bottom));
    expect(ticket.right, greaterThan(360));

    // Tucked away: the add button ignores taps until the ticket is pulled out.
    final add = find.byIcon(Icons.add_circle_outline_rounded);
    await tester.tapAt(Offset(355, ticket.center.dy));
    await tester.pumpAndSettle();
    expect(adds, 0);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(adds, 1);
  });
}
