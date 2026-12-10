import 'package:domain_features/features/liability/domain/services/liability_reminder_sync.dart';
import 'package:domain_features/features/liability/presentation/get_x/borrow_form_controller.dart';
import 'package:domain_features/features/liability/presentation/get_x/liability_form_services.dart';
import 'package:domain_features/features/liability/presentation/widgets/liability_installment_schedule_editor.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Services implements LiabilityFormServices {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoReminders implements LiabilityReminderSync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _QuickEntry implements QuickEntryHandler {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  _addButtonTests();
  test('addInstallmentPeriod adds a period when the amount is set', () {
    final c = BorrowFormController(
        _QuickEntry(),
        _NoReminders(),
        _Services(),
      );
    c.amountStr.value = '3000000';
    expect(c.canAddInstallment, isTrue);
    c.addInstallmentPeriod();
    expect(c.installmentDrafts.length, 1);
    c.addInstallmentPeriod();
    expect(c.installmentDrafts.length, 2);
  });

  testWidgets('tapping Add period shows a new row', (tester) async {
    final c = BorrowFormController(
        _QuickEntry(),
        _NoReminders(),
        _Services(),
      );
    c.amountStr.value = '3000000';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LiabilityInstallmentScheduleEditor(
              controller: c,
              activeColor: Colors.blue,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(c.installmentDrafts.length, 1);
    expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(find.byIcon(Icons.remove_circle_outline), findsNWidgets(2));
  });
}

void _addButtonTests() {
  testWidgets('Add period is hidden once the periods add up to the amount', (
    tester,
  ) async {
    final c = BorrowFormController(
        _QuickEntry(),
        _NoReminders(),
        _Services(),
      );
    c.amountStr.value = '5000000';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LiabilityInstallmentScheduleEditor(
              controller: c,
              activeColor: Colors.blue,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(TextButton), findsOneWidget);
    c.addInstallmentPeriod();
    c.installmentDrafts.first.amount.value = 3000000;
    await tester.pump();
    expect(find.byType(TextButton), findsOneWidget);
    c.addInstallmentPeriod();
    c.installmentDrafts.last.amount.value = 2000000;
    await tester.pump();
    expect(find.byType(TextButton), findsNothing);
  });
}
