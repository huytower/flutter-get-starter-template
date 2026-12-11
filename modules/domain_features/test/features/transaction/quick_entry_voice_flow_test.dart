import 'dart:async';

import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/features/transaction/domain/entities/parsed_transaction_entity.dart';
import 'package:domain_features/features/transaction/presentation/get_x/expense_form_controller.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_session.dart';
import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_voice_input.dart';
import 'package:domain_features/features/transaction/presentation/widgets/smart_entry_preview_row_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/quick_entry_voice_fakes.dart';

/// Simulates voice quick entry end to end on a real [ExpenseFormController]:
/// a fake recognizer "hears" the words, a fake AI answers, and the form (or
/// the preview sheet) shows the result.

typedef _Setup = ({
  FakeNavigationBar navigationBar,
  ExpenseFormController form,
  QuickEntrySession session,
  FakeSpeechRecognizer speech,
  FakeQuickEntryParser parser,
  BuildContext context,
});

Future<_Setup> _setUp(
  WidgetTester tester, {
  List<ParsedTransactionEntity> cloudRows = const [voiceOneCoffee],
}) async {
  final speech = FakeSpeechRecognizer();
  final parser = FakeQuickEntryParser(cloudRows);
  final navigationBar = FakeNavigationBar();
  final form = voiceExpenseForm(speech, parser, navigationBar);
  form.quickEntry.initQuickEntry();
  addTearDown(form.quickEntry.disposeQuickEntry);

  // A phone-sized window, tall enough for the preview sheet's cards.
  tester.view.physicalSize = const Size(400, 900) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: Builder(
          builder: (c) {
            context = c;
            return const SizedBox.expand();
          },
        ),
      ),
    ),
  );
  return (
    navigationBar: navigationBar,
    form: form,
    session: form.quickEntry,
    speech: speech,
    parser: parser,
    context: context,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    grantMicrophone();
  });

  testWidgets('saying "$voiceSpoken" fills the expense form, ready to submit', (
    tester,
  ) async {
    final setup = await _setUp(tester);
    final session = setup.session;

    await session.toggleVoiceQuickEntry(setup.context);
    await tester.pump();
    expect(session.hasListeningQuickEntry.value, isTrue);

    setup.speech.hear('One coffee');
    expect(session.quickEntryController.text, 'One coffee');
    setup.speech.hear(voiceSpoken, isFinal: true);
    await tester.pumpAndSettle();

    expect(setup.parser.sentTexts, [voiceSpoken]);
    expect(setup.form.amountStr.value, '1');
    expect(setup.form.selectedCategory.value?.id, 'coffee');
    expect(setup.form.selectedWalletId.value, 'w1');
    expect(setup.form.noteController.text, 'Coffee');
    expect(setup.form.canSubmit, isTrue);
    expect(find.byType(SmartEntryPreviewRowCard), findsNothing);
    expect(session.hasListeningQuickEntry.value, isFalse);
    expect(session.hasParsingQuickEntry.value, isFalse);
    expect(session.quickEntryController.text, isEmpty);
  });

  testWidgets('listens for a bounded time and a short silence', (tester) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);

    expect(setup.speech.listenFor, QuickEntryVoiceInput.listenFor);
    expect(setup.speech.pauseFor, QuickEntryVoiceInput.pauseFor);
    await setup.session.cancelVoiceQuickEntry();
  });

  testWidgets('words that come after the silence timeout are still sent', (
    tester,
  ) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);
    setup.speech.hear('One coffee');
    setup.speech.pauseEnds();
    await tester.pump();
    expect(setup.parser.sentTexts, isEmpty);

    setup.speech.hear(voiceSpoken, isFinal: true);
    await tester.pumpAndSettle();

    expect(setup.parser.sentTexts, [voiceSpoken]);
    expect(setup.form.canSubmit, isTrue);
  });

  testWidgets('without a final result, what was heard is sent after a wait', (
    tester,
  ) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);
    setup.speech.hear(voiceSpoken);
    setup.speech.pauseEnds();
    await tester.pump(QuickEntryVoiceInput.finalResultWait);
    await tester.pumpAndSettle();

    expect(setup.parser.sentTexts, [voiceSpoken]);
    expect(setup.form.canSubmit, isTrue);
  });

  testWidgets('tapping the mic again stops and sends what was heard', (
    tester,
  ) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);
    setup.speech.hear(voiceSpoken);
    await setup.session.toggleVoiceQuickEntry(setup.context);
    await tester.pump(QuickEntryVoiceInput.finalResultWait);
    await tester.pumpAndSettle();

    expect(setup.speech.stopCalls, 1);
    expect(setup.parser.sentTexts, [voiceSpoken]);
    expect(setup.session.hasListeningQuickEntry.value, isFalse);
  });

  testWidgets('a recognizer that never stops is stopped, and silence is '
      'reported', (tester) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);
    await tester.pump(
      QuickEntryVoiceInput.listenFor + QuickEntryVoiceInput.watchdogGrace,
    );
    await tester.pumpAndSettle();

    expect(setup.speech.stopCalls, 1);
    expect(setup.session.hasListeningQuickEntry.value, isFalse);
    expect(
      setup.session.quickEntryErrorKey.value,
      PrjLocaleKeys.quick_entry_voice_no_speech,
    );
    expect(setup.parser.sentTexts, isEmpty);
  });

  testWidgets('a category the user does not keep opens the preview instead '
      'of filling the form', (tester) async {
    final setup = await _setUp(
      tester,
      cloudRows: const [
        ParsedTransactionEntity(
          type: CategoryType.expense,
          amount: 1,
          categoryId: 'gym',
        ),
      ],
    );

    await setup.session.toggleVoiceQuickEntry(setup.context);
    setup.speech.hear(voiceSpoken, isFinal: true);
    await tester.pumpAndSettle();

    expect(find.byType(SmartEntryPreviewRowCard), findsOneWidget);
    expect(setup.form.amountStr.value, '0');
    expect(setup.form.canSubmit, isFalse);
  });

  testWidgets('several entries open the preview', (tester) async {
    final setup = await _setUp(
      tester,
      cloudRows: const [voiceOneCoffee, voiceOneCoffee],
    );

    await setup.session.toggleVoiceQuickEntry(setup.context);
    setup.speech.hear(voiceSpoken, isFinal: true);
    await tester.pumpAndSettle();

    expect(find.byType(SmartEntryPreviewRowCard), findsNWidgets(2));
    expect(setup.form.amountStr.value, '0');
  });

  testWidgets('a second tap while the recognizer starts cancels it', (
    tester,
  ) async {
    final setup = await _setUp(tester);

    final starting = setup.session.toggleVoiceQuickEntry(setup.context);
    await setup.session.toggleVoiceQuickEntry(setup.context);
    await starting;
    await tester.pumpAndSettle();

    expect(setup.session.hasListeningQuickEntry.value, isFalse);
    expect(setup.speech.hasListening, isFalse);
  });

  testWidgets(
    'the navigation bar is away while listening and parsing, back after',
    (tester) async {
      final setup = await _setUp(tester);
      final bar = setup.navigationBar;
      setup.parser.gate = Completer<void>();

      await setup.session.toggleVoiceQuickEntry(setup.context);
      await tester.pump();
      expect(bar.hasHeldHidden.value, isTrue);

      setup.speech.hear(voiceSpoken, isFinal: true);
      await tester.pump(const Duration(milliseconds: 100));
      expect(setup.session.hasParsingQuickEntry.value, isTrue);
      expect(bar.hasHeldHidden.value, isTrue);

      setup.parser.gate!.complete();
      await tester.pumpAndSettle();
      expect(bar.hasHeldHidden.value, isFalse);
    },
  );

  testWidgets('going to the background stops dictation and drops its words', (
    tester,
  ) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);
    setup.speech.hear('One coffee');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();

    expect(setup.speech.stopCalls, 1);
    expect(setup.session.hasListeningQuickEntry.value, isFalse);
    expect(setup.session.quickEntryController.text, isEmpty);
    expect(setup.navigationBar.hasHeldHidden.value, isFalse);
    expect(setup.parser.sentTexts, isEmpty);
  });

  testWidgets(
    'going to the background drops a parse in flight, keeps the text',
    (tester) async {
      final setup = await _setUp(tester);
      setup.parser.gate = Completer<void>();
      setup.session.quickEntryController.text = voiceSpoken;

      unawaited(setup.session.submitQuickEntry(setup.context));
      await tester.pump(const Duration(milliseconds: 100));
      expect(setup.session.hasParsingQuickEntry.value, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(setup.session.hasParsingQuickEntry.value, isFalse);
      expect(setup.navigationBar.hasHeldHidden.value, isFalse);

      // The answer arrives late: nobody looks at it.
      setup.parser.gate!.complete();
      await tester.pumpAndSettle();
      expect(setup.form.amountStr.value, '0');
      expect(setup.session.quickEntryController.text, voiceSpoken);
    },
  );

  testWidgets('an inactive app (a dialog on top) keeps dictating', (
    tester,
  ) async {
    final setup = await _setUp(tester);

    await setup.session.toggleVoiceQuickEntry(setup.context);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(setup.session.hasListeningQuickEntry.value, isTrue);
    await setup.session.cancelVoiceQuickEntry();
  });
}
