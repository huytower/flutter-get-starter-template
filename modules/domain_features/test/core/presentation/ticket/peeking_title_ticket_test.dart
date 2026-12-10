import 'dart:ui' show PointerDeviceKind;

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart' show CcTicketLabel;
import 'package:domain_features/core/presentation/widgets/ticket/peeking_title_ticket.dart';
import 'package:domain_features/core/presentation/widgets/ticket/ticket_titled_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var gridTaps = 0;

  Future<void> pump(WidgetTester tester) {
    gridTaps = 0;
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 180,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => gridTaps++,
                  ),
                ),
                const Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  child: Center(
                    widthFactor: 1,
                    child: PeekingTitleTicket(title: 'Category'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Share of the ticket's width left of the right edge of the 360 dp stack.
  double visibleShare(WidgetTester tester) {
    final ticket = tester.getRect(find.byType(CcTicketLabel));
    return (360 - ticket.left) / ticket.width;
  }

  /// A point on the part of the ticket that is on screen in every state.
  Offset onTicket(WidgetTester tester) =>
      Offset(355, tester.getCenter(find.byType(CcTicketLabel)).dy);

  testWidgets('shows 30% by default', (tester) async {
    await pump(tester);

    expect(visibleShare(tester), closeTo(0.3, 0.001));
  });

  testWidgets('a tap shows 80%, a second tap tucks it back', (tester) async {
    await pump(tester);

    await tester.tapAt(onTicket(tester));
    await tester.pumpAndSettle();
    expect(visibleShare(tester), closeTo(0.8, 0.001));

    await tester.tapAt(onTicket(tester));
    await tester.pumpAndSettle();
    expect(visibleShare(tester), closeTo(0.3, 0.001));
    expect(gridTaps, 0);
  });

  testWidgets('a tap elsewhere tucks it back and still reaches the content', (
    tester,
  ) async {
    await pump(tester);
    await tester.tapAt(onTicket(tester));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(visibleShare(tester), closeTo(0.3, 0.001));
    expect(gridTaps, 1);
  });

  testWidgets('the tucked away part does not block the content', (
    tester,
  ) async {
    await pump(tester);
    final ticket = tester.getRect(find.byType(CcTicketLabel));

    await tester.tapAt(Offset(ticket.left - 10, ticket.center.dy));
    await tester.pumpAndSettle();

    expect(gridTaps, 1);
    expect(visibleShare(tester), closeTo(0.3, 0.001));
  });

  testWidgets('hovering shows 80% and leaving tucks it back', (tester) async {
    await pump(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(20, 20));
    addTearDown(mouse.removePointer);

    await mouse.moveTo(onTicket(tester));
    await tester.pumpAndSettle();
    expect(visibleShare(tester), closeTo(0.8, 0.001));

    await mouse.moveTo(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(visibleShare(tester), closeTo(0.3, 0.001));
  });

  testWidgets('faint while tucked away, solid when pulled out', (tester) async {
    await pump(tester);

    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(CcTicketLabel),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    expect(opacity(), PeekingTitleTicket.collapsedOpacity);
    await tester.tapAt(onTicket(tester));
    await tester.pumpAndSettle();
    expect(opacity(), PeekingTitleTicket.expandedOpacity);
  });

  testWidgets('with an action, a tap runs it and the caller keeps it out', (
    tester,
  ) async {
    var hasPulledOut = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: StatefulBuilder(
                builder: (context, setState) => Align(
                  alignment: Alignment.centerRight,
                  child: PeekingTitleTicket(
                    title: 'More details',
                    hasPulledOut: hasPulledOut,
                    onTap: () => setState(() => hasPulledOut = !hasPulledOut),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(onTicket(tester));
    await tester.pumpAndSettle();
    expect(hasPulledOut, isTrue);
    expect(visibleShare(tester), closeTo(0.8, 0.001));

    // Working on the content it opened does not tuck it back.
    await tester.tapAt(const Offset(20, 400));
    await tester.pumpAndSettle();
    expect(visibleShare(tester), closeTo(0.8, 0.001));

    await tester.tapAt(onTicket(tester));
    await tester.pumpAndSettle();
    expect(hasPulledOut, isFalse);
    expect(visibleShare(tester), closeTo(0.3, 0.001));
  });

  group('with trailing actions', () {
    var actionTaps = 0;

    Future<void> pumpWithActions(WidgetTester tester) {
      actionTaps = 0;
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 360,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PeekingTitleTicket(
                    title: 'Investments',
                    trailing: GestureDetector(
                      key: const Key('action'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => actionTaps++,
                      child: const SizedBox(width: 60, height: 20),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('tucked away, the actions ignore taps; a tap pulls it out', (
      tester,
    ) async {
      await pumpWithActions(tester);
      expect(visibleShare(tester), closeTo(0.3, 0.001));

      await tester.tapAt(onTicket(tester));
      await tester.pumpAndSettle();

      expect(actionTaps, 0);
      final ticket = tester.getRect(find.byType(CcTicketLabel));
      // Out all the way but the end stub (26 dp before scaling).
      final hidden = ticket.right - 360;
      expect(hidden, greaterThan(0));
      expect(hidden, lessThan(ticket.width * (1 - 0.8)));
    });

    testWidgets('pulled out, the actions are on screen and run', (
      tester,
    ) async {
      await pumpWithActions(tester);
      await tester.tapAt(onTicket(tester));
      await tester.pumpAndSettle();

      final action = tester.getRect(find.byKey(const Key('action')));
      expect(action.right, lessThanOrEqualTo(360));
      await tester.tapAt(action.center);
      await tester.pumpAndSettle();

      expect(actionTaps, 1);
    });
  });

  testWidgets('sits at the right edge, past it by the outset, of any content', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 348,
              child: TicketTitledContent(
                title: 'Wallet',
                endOutset: 12,
                child: Text('empty'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(visibleShare(tester), closeTo(0.3, 0.001));
    expect(
      tester.getSize(find.byType(CcTicketLabel)).height,
      greaterThanOrEqualTo(32),
    );
  });
}
