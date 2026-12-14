import 'package:cc_micro_features/export_micro_features.dart'
    show
        CcAssistantLauncher,
        CcAssistantMessage,
        CcAssistantPage,
        CcAssistantViewState;
import 'package:cc_sdk/export_cc_sdk.dart' show CcSpeechRecognizer;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart'
    show CcContextExtension, CcHorizontalFadeScrollView, CcInputBarLayout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

void main() {
  for (final style in AppStyle.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Assistant uses $style artwork and $brightness theme', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 680);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final theme = brightness == Brightness.dark
            ? createDarkTheme(style)
            : createLightTheme(style);
        final asset = 'assets/icon/ic_chat_assistant_${style.name}.webp';
        final bytes = await tester.runAsync(() => rootBundle.load(asset));
        expect(bytes?.lengthInBytes, greaterThan(0));

        Widget themed(WidgetBuilder builder) => MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(builder: builder),
        );

        await tester.pumpWidget(
          themed(
            (context) => Scaffold(
              body: CcAssistantLauncher(
                label: 'Open Assistant',
                artwork: context.assistantArtwork,
                onOpen: () {},
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        final button = find.byType(FloatingActionButton);
        final icon = find.descendant(of: button, matching: find.byType(Image));
        expect(tester.widget<Image>(icon).image, AssetImage(asset));

        Widget chat(CcAssistantViewState state) => themed(
          (context) => CcAssistantPage(
            title: 'Bookkeeping Assistant',
            intro: 'Tell me what to record or check in your book.',
            speech: _UnusedSpeech(),
            artwork: context.assistantArtwork,
            state: state,
            onSend: (_, _) async => true,
          ),
        );
        await tester.pumpWidget(
          chat(
            const CcAssistantViewState(
              suggestions: [(label: 'Record an expense', prompt: 'Record ')],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Image>(find.byType(Image)).image,
          AssetImage(asset),
        );
        expect(find.byType(CcInputBarLayout), findsOneWidget);
        expect(find.byType(CcHorizontalFadeScrollView), findsOneWidget);
        final input = find.byType(TextField);
        final themedStyle = tester.element(input).ccTextTheme.bodyMedium;
        final inputStyle = tester.widget<TextField>(input).style;
        expect(inputStyle?.fontFamily, themedStyle?.fontFamily);
        expect(inputStyle?.fontSize, themedStyle?.fontSize);
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          theme.colorScheme.surface,
        );

        await tester.pumpWidget(
          chat(
            const CcAssistantViewState(
              messages: [CcAssistantMessage('Recorded and verified')],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Recorded and verified'), findsOneWidget);
        expect(tester.widget<Image>(find.byType(Image)).opacity?.value, 0.1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

class _UnusedSpeech extends Fake implements CcSpeechRecognizer {}
