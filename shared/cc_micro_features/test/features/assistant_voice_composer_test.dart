import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_composer.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_composer_toolbar.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_pulse_dots.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    Localization.load(
      const Locale('en'),
      translations: Translations(CcMfTranslations.mapLocales['en']!),
    );
  });

  for (final hasManualStop in [false, true]) {
    testWidgets('voice waits for Send after stop: $hasManualStop', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const permissions = MethodChannel(
        'flutter.baseflow.com/permissions/methods',
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        permissions,
        (call) async => call.method == 'requestPermissions'
            ? {for (final permission in call.arguments as List) permission: 1}
            : 1,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          permissions,
          null,
        ),
      );
      final text = TextEditingController();
      final focus = FocusNode();
      final speech = _Speech();
      String? sent;
      addTearDown(text.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('en')],
          path: 'test-translations',
          assetLoader: _Strings(),
          child: MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: CcAssistantComposer(
                  text: text,
                  focus: focus,
                  speech: speech,
                  hasBusy: false,
                  onSend: (value, _) async {
                    sent = value;
                    return true;
                  },
                  options: CcAssistantComposerOptions(
                    gradient: const LinearGradient(
                      colors: [Colors.blue, Colors.pink],
                    ),
                    foreground: Colors.white,
                    hasImageInput: false,
                    confirmLabel: 'Confirm',
                    stopLabel: 'Stop request',
                    describeDraft: (value) => CcAssistantDraft(
                      progress: value.isEmpty
                          ? null
                          : (
                              filled: value.contains('Cash')
                                  ? 3
                                  : value.contains('100')
                                  ? 1
                                  : 0,
                              total: 3,
                              label: value.contains('Cash')
                                  ? 'Ready'
                                  : 'Amount?',
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Dictate'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Listening'), findsOneWidget);
      expect(find.byType(CcAssistantPulseDots), findsOneWidget);
      speech.hear('Receive 100');
      await tester.pump();
      expect(text.text, 'Receive 100');
      expect(
        tester
            .widget<CcAssistantComposerToolbar>(
              find.byType(CcAssistantComposerToolbar),
            )
            .draft!
            .progress!
            .filled,
        1,
      );
      const sentence = 'Receive 100 salary into wallet Cash';
      speech.hear(sentence);
      await tester.pump();
      expect(text.text, sentence);
      expect(
        tester
            .widget<CcAssistantComposerToolbar>(
              find.byType(CcAssistantComposerToolbar),
            )
            .draft!
            .progress!
            .filled,
        3,
      );
      expect(find.text('Listening'), findsOneWidget);
      expect(sent, isNull);
      if (hasManualStop) {
        await tester.tap(find.byTooltip('Stop dictation'));
      } else {
        await speech.stopListening();
      }
      await tester.pumpAndSettle();
      expect(find.text('Listening'), findsNothing);
      expect(find.text('Ready'), findsOneWidget);
      expect(sent, isNull);
      await tester.tap(find.byTooltip('Confirm'));
      await tester.pumpAndSettle();
      expect(sent, sentence);
      expect(text.text, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Strings extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      CcMfTranslations.mapLocales['en']!;
}

class _Speech implements CcSpeechRecognizer {
  @override
  bool hasListening = false;
  late void Function(String, bool) _onResult;
  void Function()? _onStopped;
  void hear(String words) => _onResult(words, false);
  @override
  Future<List<String>> localeIds() async => ['en_US'];
  @override
  Future<bool> startListening({
    required void Function(String, bool) onResult,
    void Function()? onListeningStopped,
    String? localeId,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    hasListening = true;
    _onResult = onResult;
    _onStopped = onListeningStopped;
    return true;
  }

  @override
  Future<void> stopListening() async {
    hasListening = false;
    _onStopped?.call();
  }
}
