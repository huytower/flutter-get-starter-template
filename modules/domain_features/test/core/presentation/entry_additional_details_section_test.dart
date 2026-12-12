import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/entry_additional_details_section.dart';
import 'package:domain_features/core/presentation/widgets/entry_details_sheet.dart';
import 'package:domain_features/core/presentation/widgets/ticket/peeking_title_ticket.dart';
// Loads the real strings without the EasyLocalization widget and its storage.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';

void main() {
  late Rx<DateTime> date;
  late TextEditingController note;

  setUpAll(() async {
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  setUp(() {
    date = DateTime.now().obs;
    note = TextEditingController();
  });

  Future<void> pump(
    WidgetTester tester, {
    bool hasInlineContent = false,
    bool hideDate = false,
  }) {
    tester.view.physicalSize = const Size(590, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryAdditionalDetailsSection(
            date: date,
            onDateSelected: (value) => date.value = value,
            noteController: note,
            activeColor: Colors.teal,
            hasInlineContent: hasInlineContent,
            hideDate: hideDate,
          ),
        ),
      ),
    );
  }

  Future<void> tapTicket(WidgetTester tester) async {
    final ticket = find.byType(CcTicketLabel);
    await tester.tapAt(
      tester.getTopLeft(ticket) + Offset(10, tester.getSize(ticket).height / 2),
    );
    await tester.pumpAndSettle();
  }

  bool hasTicketPulledOut(WidgetTester tester) => tester
      .widget<PeekingTitleTicket>(find.byType(PeekingTitleTicket))
      .hasPulledOut;

  testWidgets('the form shows only the ticket', (tester) async {
    await pump(tester);

    expect(find.byType(CcTicketLabel), findsOneWidget);
    expect(find.byType(CcQuickDateRow), findsNothing);
    expect(find.byType(CcNoteInputField), findsNothing);
  });

  testWidgets('a tap opens date and note in a sheet; OK closes it', (
    tester,
  ) async {
    await pump(tester);
    await tapTicket(tester);

    expect(find.byType(EntryDetailsSheet), findsOneWidget);
    expect(find.byType(CcQuickDateRow), findsOneWidget);
    expect(find.byType(CcNoteInputField), findsOneWidget);
    expect(hasTicketPulledOut(tester), isTrue);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(EntryDetailsSheet), findsNothing);
    expect(hasTicketPulledOut(tester), isFalse);
  });

  testWidgets('the sheet follows the chosen date and keeps the note', (
    tester,
  ) async {
    await pump(tester);
    await tapTicket(tester);

    await tester.tap(find.text('Hôm qua', findRichText: true));
    await tester.enterText(find.byType(TextField), 'mua nước');
    await tester.pumpAndSettle(const Duration(seconds: 1));

    final shown = tester.widget<CcQuickDateRow>(find.byType(CcQuickDateRow));
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    expect(DateUtils.isSameDay(shown.selectedDate, yesterday), isTrue);
    // The text brings up the copy and clear buttons.
    expect(find.byType(CcClearButton), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapTicket(tester);

    expect(find.text('mua nước'), findsOneWidget);
    expect(note.text, 'mua nước');
    expect(tester.takeException(), isNull);
  });

  testWidgets('with room in the form: the fields, no ticket', (tester) async {
    await pump(tester, hasInlineContent: true);

    expect(find.byType(CcTicketLabel), findsNothing);
    expect(find.byType(CcQuickDateRow), findsOneWidget);
    expect(find.byType(CcNoteInputField), findsOneWidget);
  });

  testWidgets('editing: the note only', (tester) async {
    await pump(tester, hasInlineContent: true, hideDate: true);

    expect(find.byType(CcQuickDateRow), findsNothing);
    expect(find.byType(CcNoteInputField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
