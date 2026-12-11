import 'dart:async';
import 'dart:typed_data';

import 'package:domain_features/features/transaction/presentation/get_x/quick_entry_session.dart';
import 'package:domain_features/features/transaction/presentation/helper/receipt_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/quick_entry_voice_fakes.dart';

/// Every form (expense, income, investment, borrow, lend) owns the same quick
/// entry: while it listens or parses, with a dictation, a camera shot or a
/// gallery photo, the navigation bar is away; leaving the app drops the work.
/// Camera and gallery both end in `resolvePickedReceipts`, which is what the
/// photo cases drive (the pickers themselves are platform plugins).

final _receipt = ReceiptImage(
  path: 'receipt.jpg',
  bytes: Uint8List.fromList([1, 2, 3]),
  mimeType: 'image/jpeg',
);

/// What the camera and gallery buttons do: take the parse lock (see
/// `QuickEntryImageInput.scanReceipt`), then send the picked photos.
Future<void> _scan(
  QuickEntrySession session,
  BuildContext context,
  List<ReceiptImage> images,
) {
  session.hasParsingQuickEntry.value = true;
  return session.resolvePickedReceipts(context, images);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    grantMicrophone();
  });

  for (final kind in VoiceForm.values) {
    group('${kind.name} form', () {
      late FakeSpeechRecognizer speech;
      late FakeQuickEntryParser parser;
      late FakeNavigationBar bar;
      late QuickEntrySession session;
      late BuildContext context;

      Future<void> pumpForm(WidgetTester tester) async {
        speech = FakeSpeechRecognizer();
        parser = FakeQuickEntryParser(const [voiceOneCoffee]);
        bar = FakeNavigationBar();
        session = voiceForm(kind, speech, parser, bar).quickEntry;
        session.initQuickEntry();
        addTearDown(session.disposeQuickEntry);
        tester.view.physicalSize = const Size(400, 900) * 2;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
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
      }

      testWidgets('voice: bar away while listening, back when it stops', (
        tester,
      ) async {
        await pumpForm(tester);
        await session.toggleVoiceQuickEntry(context);
        await tester.pump();
        expect(session.hasListeningQuickEntry.value, isTrue);
        expect(bar.hasHeldHidden.value, isTrue);

        await session.cancelVoiceQuickEntry();
        await tester.pump();
        expect(bar.hasHeldHidden.value, isFalse);
      });

      testWidgets('voice: going to the background closes the mic', (
        tester,
      ) async {
        await pumpForm(tester);
        await session.toggleVoiceQuickEntry(context);
        speech.hear('One coffee');
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pumpAndSettle();

        expect(speech.stopCalls, 1);
        expect(session.hasListeningQuickEntry.value, isFalse);
        expect(session.quickEntryController.text, isEmpty);
        expect(bar.hasHeldHidden.value, isFalse);
        expect(parser.sentTexts, isEmpty);
      });

      testWidgets('camera / gallery: bar away while the AI reads the photo', (
        tester,
      ) async {
        await pumpForm(tester);
        parser.gate = Completer<void>();

        unawaited(_scan(session, context, [_receipt]));
        await tester.pump(const Duration(milliseconds: 100));
        expect(session.hasParsingQuickEntry.value, isTrue);
        expect(bar.hasHeldHidden.value, isTrue);

        parser.gate!.complete();
        await tester.pumpAndSettle();
        expect(session.hasParsingQuickEntry.value, isFalse);
        expect(bar.hasHeldHidden.value, isFalse);
      });

      testWidgets('camera / gallery: going to the background drops the call', (
        tester,
      ) async {
        await pumpForm(tester);
        parser.gate = Completer<void>();
        session.quickEntryController.text = 'typed note';

        unawaited(_scan(session, context, [_receipt]));
        await tester.pump(const Duration(milliseconds: 100));
        expect(session.hasParsingQuickEntry.value, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(session.hasParsingQuickEntry.value, isFalse);
        expect(bar.hasHeldHidden.value, isFalse);

        // The answer arrives late: nothing is shown or filled from it.
        parser.gate!.complete();
        await tester.pumpAndSettle();
        expect(session.quickEntryErrorKey.value, isNull);
        expect(session.hasParsingQuickEntry.value, isFalse);
        expect(session.quickEntryController.text, 'typed note');
      });

      testWidgets('several photos (gallery): same on the batch path', (
        tester,
      ) async {
        await pumpForm(tester);
        parser.gate = Completer<void>();

        unawaited(_scan(session, context, [_receipt, _receipt]));
        await tester.pump(const Duration(milliseconds: 100));
        expect(bar.hasHeldHidden.value, isTrue);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(session.hasParsingQuickEntry.value, isFalse);
        expect(bar.hasHeldHidden.value, isFalse);
        parser.gate!.complete();
        await tester.pumpAndSettle();
      });
    });
  }
}
