// Renders voice quick entry step by step on a real expense form (quick entry
// bar, amount, wallet, submit): tap the mic, the words appear, the AI reads
// them, the form is filled; and an unclear result opening the preview sheet.
// Checks what each step shows; with QUICK_ENTRY_SHOTS set to a folder, also
// writes the steps side by side to voice_quick_entry.png there.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/features/transaction/domain/entities/parsed_transaction_entity.dart';
import 'package:domain_features/features/transaction/presentation/get_x/expense_form_controller.dart';
import 'package:domain_features/features/transaction/presentation/widgets/form_amount_section.dart';
import 'package:domain_features/features/transaction/presentation/widgets/form_wallet_section.dart';
import 'package:domain_features/features/transaction/presentation/widgets/quick_entry_section.dart';
import 'package:domain_features/features/transaction/presentation/widgets/smart_entry_preview_row_card.dart';
import 'package:domain_features/features/transaction/presentation/widgets/voice_ripple_animation_widget.dart';
import 'package:easy_localization/easy_localization.dart' as el;
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Translations;
import 'package:message/export_message.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/export_theme.dart';

import '../../support/quick_entry_voice_fakes.dart';

const _shot = Key('shot');
const _frameSize = Size(400, 720);

/// Roboto and the Material icons from the Flutter SDK, so text and icons are
/// drawn as on a phone rather than as test boxes.
Future<void> _loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  const files = [
    'roboto-regular.ttf',
    'roboto-bold.ttf',
    'materialicons-regular.otf',
  ];
  if (!files.every((name) => File('$dir/$name').existsSync())) return;
  Future<ByteData> bytes(String name) async =>
      ByteData.sublistView(await File('$dir/$name').readAsBytes());
  await (FontLoader('Roboto')
        ..addFont(bytes('roboto-regular.ttf'))
        ..addFont(bytes('roboto-bold.ttf')))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(bytes('materialicons-regular.otf'))).load();
}

ThemeData _theme() {
  final base = createLightTheme();
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
  );
}

/// The quick entry bar over the expense form's own fields, as on the
/// transaction page (the category grid shown as the chosen category).
class _VoiceScreen extends StatelessWidget {
  const _VoiceScreen(this.form);

  final ExpenseFormController form;

  @override
  Widget build(BuildContext context) {
    final session = form.quickEntry;
    final accent = context.expenseAccent;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(() {
                final errorKey = session.quickEntryErrorKey.value;
                return QuickEntrySection(
                  controller: session.quickEntryController,
                  hasParsing: session.hasParsingQuickEntry.value,
                  hasListening: session.hasListeningQuickEntry.value,
                  errorText: errorKey != null ? el.tr(errorKey) : null,
                  hintText: 'spend phone \$100 by cash',
                  activeColor: accent,
                  onSubmitted: (_) {},
                  onMicTap: () {},
                  onScanTap: () {},
                );
              }),
              const CcSpaceLG(),
              Obx(() => _buildCategory(context, form.selectedCategory.value)),
              const CcSpaceMD(),
              FormAmountSection(
                controller: form,
                label: el.tr(PrjLocaleKeys.transaction_amount),
                activeColor: accent,
                fieldKey: GlobalKey(),
              ),
              const CcSpaceSM(),
              FormWalletSection(
                controller: form,
                label: el.tr(PrjLocaleKeys.transaction_source_expense),
                activeColor: accent,
              ),
              const CcSpaceLG(),
              Obx(
                () => CcSubmitButton(
                  text: el.tr(PrjLocaleKeys.transaction_record_expense),
                  hasSubmitting: form.hasSubmitting.value,
                  hasEnabled: form.canSubmit,
                  onTap: () {},
                  activeColor: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategory(BuildContext context, CategoryEntity? category) {
    return Row(
      children: [
        CcText(
          el.tr(PrjLocaleKeys.transaction_category),
          textStyle: context.ccTextTheme.labelLarge,
        ),
        const CcSpaceSM(),
        Chip(label: Text(category != null ? el.tr(category.nameKey) : '—')),
      ],
    );
  }
}

Future<void> _pumpScreen(WidgetTester tester, ExpenseFormController form) {
  tester.view.physicalSize = _frameSize * 2;
  tester.view.devicePixelRatio = 2;
  return tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      builder: (context, child) => RepaintBoundary(key: _shot, child: child),
      home: _VoiceScreen(form),
    ),
  );
}

Future<ui.Image?> _capture(WidgetTester tester) async {
  if (Platform.environment['QUICK_ENTRY_SHOTS'] == null) return null;
  return tester.runAsync(() {
    final boundary =
        tester.renderObject(find.byKey(_shot)) as RenderRepaintBoundary;
    return boundary.toImage(pixelRatio: 1.5);
  });
}

/// Lays the [frames] out side by side under their captions and writes them.
Future<void> _writeStoryboard(
  WidgetTester tester,
  List<(String, ui.Image?)> frames,
) async {
  final dir = Platform.environment['QUICK_ENTRY_SHOTS'];
  if (dir == null) return;
  tester.view.physicalSize = Size(_frameSize.width * frames.length + 40, 820);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      home: RepaintBoundary(
        key: _shot,
        child: Material(
          color: const Color(0xFFEDEFF3),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (caption, image) in frames)
                  SizedBox(
                    width: _frameSize.width,
                    child: Column(
                      children: [
                        Text(
                          caption,
                          style: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: RawImage(image: image, width: 384),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() async {
    final boundary =
        tester.renderObject(find.byKey(_shot)) as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(
      '$dir/voice_quick_entry.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadRealFonts();
    const locale = Locale('en');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    grantMicrophone();
  });

  tearDown(Get.reset);

  testWidgets('voice entry, step by step', (tester) async {
    addTearDown(tester.view.reset);
    final speech = FakeSpeechRecognizer();
    final parser = FakeQuickEntryParser(const [voiceOneCoffee]);
    final form = voiceExpenseForm(speech, parser);
    final session = form.quickEntry;
    final frames = <(String, ui.Image?)>[];

    await _pumpScreen(tester, form);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(_VoiceScreen));
    frames.add(('1 · Tap the mic', await _capture(tester)));

    await session.toggleVoiceQuickEntry(context);
    speech.hear('One coffee, one');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(VoiceRippleAnimationWidget), findsOneWidget);
    expect(find.text('One coffee, one'), findsOneWidget);
    frames.add(('2 · Listening, words appear', await _capture(tester)));

    parser.gate = Completer<void>();
    speech.hear(voiceSpoken, isFinal: true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(VoiceRippleAnimationWidget), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    frames.add(('3 · Mic off, AI reading', await _capture(tester)));

    parser.gate!.complete();
    await tester.pumpAndSettle();
    expect(form.canSubmit, isTrue);
    expect(find.text('Coffee'), findsOneWidget);
    frames.add(('4 · Form filled, submit on', await _capture(tester)));

    await _writeStoryboard(tester, [...frames, await _unclearFrame(tester)]);
  });
}

/// A category the user turned off: the preview sheet opens instead.
Future<(String, ui.Image?)> _unclearFrame(WidgetTester tester) async {
  final speech = FakeSpeechRecognizer();
  final parser = FakeQuickEntryParser(const [
    ParsedTransactionEntity(
      type: CategoryType.expense,
      amount: 1,
      categoryId: 'gym',
      note: 'Gym',
    ),
  ]);
  final form = voiceExpenseForm(speech, parser);
  await _pumpScreen(tester, form);
  await tester.pumpAndSettle();

  final context = tester.element(find.byType(_VoiceScreen));
  await form.quickEntry.toggleVoiceQuickEntry(context);
  speech.hear('One gym class, one dollar', isFinal: true);
  await tester.pumpAndSettle();

  expect(find.byType(SmartEntryPreviewRowCard), findsOneWidget);
  expect(form.canSubmit, isFalse);
  return ('5 · Unclear: preview, saves directly', await _capture(tester));
}
