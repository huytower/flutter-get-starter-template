import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_processing_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'dots pulse in sequence without moving the card and respect reduced motion',
    (tester) async {
      Widget page({bool hasReducedMotion = false}) => MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: hasReducedMotion),
            child: const CcAssistantProcessingMessage(stage: 'Reading request'),
          ),
        ),
      );
      List<double> scales() => tester
          .widgetList<ScaleTransition>(
            find.descendant(
              of: find.byType(CcAssistantProcessingMessage),
              matching: find.byType(ScaleTransition),
            ),
          )
          .map((dot) => dot.scale.value)
          .toList();

      await tester.pumpWidget(page());
      final bounds = tester.getRect(find.byType(CcAssistantProcessingMessage));
      expect(scales(), [0.6, 0.6, 0.6]);
      await tester.pump(const Duration(milliseconds: 180));
      expect(scales()[0], greaterThan(scales()[1]));
      expect(scales()[1], closeTo(scales()[2], 0.001));
      await tester.pump(const Duration(milliseconds: 420));
      expect(scales()[1], greaterThan(scales()[0]));
      expect(scales()[1], greaterThan(scales()[2]));
      expect(tester.getRect(find.byType(CcAssistantProcessingMessage)), bounds);

      await tester.pumpWidget(page(hasReducedMotion: true));
      final stationary = scales();
      await tester.pump(const Duration(seconds: 2));
      expect(scales(), stationary);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(page());
      await tester.pump(const Duration(milliseconds: 180));
      expect(scales()[0], greaterThan(scales()[1]));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
