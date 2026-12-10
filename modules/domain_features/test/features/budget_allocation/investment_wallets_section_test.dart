import 'package:cc_sdk_ui/export_cc_sdk_ui.dart' show CcTicketLabel;
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/features/budget_allocation/presentation/widgets/investment_wallets_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGuideline implements GuidelineProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const heroKey = Key('hero');

  Future<void> pump(WidgetTester tester, {required VoidCallback onAdd}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: InvestmentWalletsSection(
                guideline: _FakeGuideline(),
                hero: const SizedBox(key: heroKey, height: 100),
                wallets: const [],
                onAddInvestment: onAdd,
                onSeeAll: () {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the ticket lies on the seam under the banner, at the right', (
    tester,
  ) async {
    await pump(tester, onAdd: () {});
    await tester.pumpAndSettle();

    final hero = tester.getRect(find.byKey(heroKey));
    final ticket = tester.getRect(find.byType(CcTicketLabel));

    // Over the banner's bottom edge and the top of the list below it.
    expect(ticket.top, lessThan(hero.bottom));
    expect(ticket.bottom, greaterThan(hero.bottom));
    // Tucked at the right edge.
    expect(ticket.left, greaterThan(180));
    expect(ticket.right, greaterThan(360));
  });

  testWidgets('add runs only once the ticket is pulled out', (tester) async {
    var adds = 0;
    await pump(tester, onAdd: () => adds++);
    await tester.pumpAndSettle();

    final addIcon = find.byIcon(Icons.add_circle_outline_rounded);
    final ticket = tester.getRect(find.byType(CcTicketLabel));
    await tester.tapAt(Offset(355, ticket.center.dy));
    await tester.pumpAndSettle();
    expect(adds, 0);

    await tester.tap(addIcon);
    await tester.pumpAndSettle();
    expect(adds, 1);
  });
}
