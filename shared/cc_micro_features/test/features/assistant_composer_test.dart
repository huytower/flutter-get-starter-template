import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_composer.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_image_source_sheet.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_message_bubble.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(
    () => Localization.load(
      const Locale('en'),
      translations: Translations(CcMfTranslations.mapLocales['en']!),
    ),
  );
  testWidgets('image picker fallback cancels without losing the draft', (
    tester,
  ) async {
    final text = TextEditingController(text: 'Keep my sentence.');
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(_composer(text, focus));
    await tester.tap(find.byIcon(Icons.camera_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(CcAssistantImageSourceSheet), findsOneWidget);
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(text.text, 'Keep my sentence.');
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });

  testWidgets(
    'Copy keeps the whole draft and Clear resets it without opening keyboard',
    (tester) async {
      final text = TextEditingController(text: 'Receive 100 into Cash');
      final focus = FocusNode();
      addTearDown(text.dispose);
      addTearDown(focus.dispose);
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData')
            copied = (call.arguments as Map)['text'] as String;
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(_composer(text, focus));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Copy text'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(copied, 'Receive 100 into Cash');
      expect(text.text, copied);
      expect(focus.hasFocus, isFalse);
      await tester.tap(find.byTooltip('Clear text'));
      await tester.pumpAndSettle();
      expect(text.text, isEmpty);
      expect(find.byTooltip('Copy text'), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );

  testWidgets('suggestions fill without opening the keyboard', (tester) async {
    final text = TextEditingController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _composer(
        text,
        focus,
        draft: CcAssistantDraft(
          suggestions: [
            (
              label: 'Fill draft',
              icon: null,
              apply: (_) async => 'Selected text',
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Fill draft'));
    await tester.pumpAndSettle();
    expect(text.text, 'Selected text');
    expect(focus.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('Fill draft'));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets('input grows and shrinks with reduced motion $reducedMotion', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = TextEditingController();
      final focus = FocusNode();
      addTearDown(text.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _composer(text, focus, reducedMotion: reducedMotion),
      );
      await tester.pumpAndSettle();
      final field = find.byType(TextField);
      final height = tester.getSize(field).height;
      final editor = tester.widget<TextField>(field);
      expect(editor.minLines, 1);
      expect(editor.maxLines, 2);
      final animations = find.ancestor(
        of: field,
        matching: find.byType(AnimatedSize),
      );
      if (reducedMotion) {
        expect(animations, findsNothing);
      } else {
        expect(
          tester.widget<AnimatedSize>(animations.first).duration,
          const Duration(milliseconds: 200),
        );
      }
      await tester.enterText(
        field,
        List.filled(12, 'A natural sentence.').join(' '),
      );
      await tester.pumpAndSettle();
      final expanded = tester.getSize(field).height;
      expect(expanded, greaterThan(height));
      await tester.enterText(field, List.filled(25, 'More words.').join(' '));
      await tester.pumpAndSettle();
      expect(tester.getSize(field).height, expanded);
      await tester.enterText(field, '');
      await tester.pumpAndSettle();
      expect(tester.getSize(field).height, height);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('clarifications stay light and transaction cards have no tail', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const CcAssistantMessageBubble(
                hasConversationStyle: true,
                message: CcAssistantMessage('Which wallet?'),
              ),
              CcAssistantMessageBubble(
                hasConversationStyle: true,
                message: CcAssistantMessage(
                  'Existing transaction',
                  action: (
                    label: 'Open transaction',
                    onPressed: () => opened = true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final question = find.ancestor(
      of: find.text('Which wallet?'),
      matching: find.byType(CcAssistantMessageBubble),
    );
    expect(
      find.descendant(of: question, matching: find.byType(DecoratedBox)),
      findsNothing,
    );
    expect(find.byType(ClipPath), findsNothing);
    await tester.tap(find.text('Open transaction'));
    expect(opened, isTrue);
  });
}

Widget _composer(
  TextEditingController text,
  FocusNode focus, {
  bool reducedMotion = false,
  CcAssistantDraft draft = const CcAssistantDraft(),
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
    child: child!,
  ),
  home: Scaffold(
    body: Align(
      alignment: Alignment.bottomCenter,
      child: CcAssistantComposer(
        text: text,
        focus: focus,
        speech: _Speech(),
        hasBusy: false,
        onSend: (_, _) async => true,
        options: CcAssistantComposerOptions(
          gradient: const LinearGradient(colors: [Colors.blue, Colors.green]),
          foreground: Colors.white,
          describeDraft: (_) => draft,
          confirmLabel: 'Confirm',
          stopLabel: 'Stop',
        ),
      ),
    ),
  ),
);

class _Speech extends Fake implements CcSpeechRecognizer {}
