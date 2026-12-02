import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/entry_submit_section.dart';
import 'package:domain_features/core/presentation/widgets/ticket/peeking_title_ticket.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../adaptive/adaptive_test_devices.dart';

const _submit = Key('submit');

// The ticket of an entry form: on a flip phone cover it floats over the submit
// row (no row of its own); on every other window it keeps its row.
void main() {
  Future<void> pump(
    WidgetTester tester,
    CcReferenceWindow window, {
    bool hasTicket = true,
  }) async {
    setTestDevice(tester, window);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CcSideSafeArea(
            bleedCoverEnd: true,
            child: SingleChildScrollView(
              child: CcFormCard(
                bleedCoverEnd: true,
                child: EntrySubmitSection(
                  hasTicket: hasTicket,
                  details: const Align(
                    alignment: Alignment.centerRight,
                    heightFactor: 1,
                    child: PeekingTitleTicket(title: 'More details'),
                  ),
                  // Like CcSubmitButton: centred, 60% of the width.
                  submit: const Center(
                    child: FractionallySizedBox(
                      widthFactor: 0.6,
                      child: SizedBox(key: _submit, height: 40),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Rect ticket(WidgetTester tester) =>
      tester.getRect(find.byType(PeekingTitleTicket));

  /// Left edge of the part of the ticket in view while tucked away.
  double visibleLeft(WidgetTester tester) {
    final tag = ticket(tester);
    return tag.left +
        tag.width * (1 - PeekingTitleTicket.collapsedVisibleShare);
  }

  Rect submit(WidgetTester tester) => tester.getRect(find.byKey(_submit));

  testWidgets('flip cover: the ticket shares the row of the button', (
    tester,
  ) async {
    await pump(tester, CcReferenceWindows.flipCover);

    final button = submit(tester);
    final tag = ticket(tester);
    expect(tag.center.dy, closeTo(button.center.dy, 1));
    // Beside the button, not over it, and never under the status column.
    expect(visibleLeft(tester), greaterThan(button.right));
    final card = tester.getRect(find.byType(CcFormCard));
    expect(tag.right, lessThanOrEqualTo(card.right + 24));
  });

  testWidgets('flip cover: no empty row above the button', (tester) async {
    await pump(tester, CcReferenceWindows.flipCover);
    final overlaid =
        submit(tester).top - tester.getRect(find.byType(CcFormCard)).top;

    await pump(tester, CcReferenceWindows.phone);
    final stacked =
        submit(tester).top - tester.getRect(find.byType(CcFormCard)).top;

    // The button is higher in its card than when the ticket has its own row.
    expect(overlaid, lessThan(stacked));
  });

  testWidgets('other windows: the ticket keeps its own row above', (
    tester,
  ) async {
    for (final window in [
      CcReferenceWindows.phone,
      CcReferenceWindows.tablet10,
      CcReferenceWindows.foldInner,
    ]) {
      await pump(tester, window);
      expect(ticket(tester).bottom, lessThanOrEqualTo(submit(tester).top));
    }
  });

  testWidgets('inline fields always keep their row, even on a cover', (
    tester,
  ) async {
    await pump(tester, CcReferenceWindows.flipCover, hasTicket: false);

    expect(ticket(tester).bottom, lessThanOrEqualTo(submit(tester).top));
  });
}
