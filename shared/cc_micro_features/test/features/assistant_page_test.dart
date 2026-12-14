import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a host can supply suggestions and receive an edited prompt', (
    tester,
  ) async {
    String? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: CcAssistantPage(
          title: 'Delivery help',
          intro: 'Ask about a delivery',
          speech: _UnusedSpeechRecognizer(),
          state: const CcAssistantViewState(
            suggestions: [(label: 'Track a parcel', prompt: 'Track parcel ')],
          ),
          onSend: (text, image) async {
            sent = text;
            expect(image, isNull);
            return true;
          },
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('Track a parcel'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Track parcel ');
    expect(
      field.controller!.selection.baseOffset,
      field.controller!.text.length,
    );

    await tester.enterText(find.byType(TextField), 'Track parcel 123');
    await tester.tap(find.byTooltip(el.tr(CcMfLocaleKeys.assistant_send)));
    await tester.pump();
    expect(sent, 'Track parcel 123');
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('the launcher reserves an area above the host bottom inset', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(bottom: 72)),
              child: CcAssistantLauncher(
                label: 'Open help',
                onOpen: () => opened = true,
                child: Builder(
                  builder: (context) => Text(
                    MediaQuery.paddingOf(context).bottom.toStringAsFixed(0),
                    key: const Key('body-inset'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final label = tester.widget<Text>(find.byKey(const Key('body-inset')));
    expect(double.parse(label.data!), greaterThan(72));
    final button = find.byType(FloatingActionButton);
    expect(
      tester.getRect(button).bottom,
      lessThan(tester.getRect(find.byType(Scaffold)).bottom - 72),
    );
    await tester.tap(button);
    expect(opened, isTrue);
  });
}

class _UnusedSpeechRecognizer implements CcSpeechRecognizer {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
