import 'dart:convert';

import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_sdk/export_cc_sdk.dart' show CcAiImage, CcSpeechRecognizer;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart'
    show CcReferenceWindows, CcPickerSheetFrame;
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_explicit_fields.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/assistant_verified_result.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/financial_assistant_draft_suggestions.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import 'adaptive_test_devices.dart';

const _draft =
    'Ghi chi 40.000 đ cà phê hôm nay, ví Tiền mặt, danh mục Ăn uống.';
const _confirm = 'Xác nhận ghi';
const _stop = 'Dừng yêu cầu';

void main() {
  test(
    'Explicit form text preserves four fields and only asks for category',
    () async {
      final now = DateTime(2026, 12, 16);
      final catalog = AssistantCatalog([
        WalletEntity(
          id: 'cash',
          name: '',
          balance: 90000,
          iconCode: 0,
          type: WalletType.cash,
          createdAt: now,
          updatedAt: now,
        ),
      ], []);
      const fields = AssistantExplicitFields();
      final request = fields.apply(
        'Ghi khoản chi số tiền 85.000đ, Ví: Tiền mặt, Ngày: 2026-12-16, Ghi chú: quan 1',
        const AssistantRequest(action: 'record'),
        catalog,
      );
      expect(request.amount, 85000);
      expect(request.type, 'expense');
      expect(request.walletId, 'cash');
      expect(request.date, now);
      expect(request.note, 'quan 1');
      expect(fields.missing(request, catalog), [
        el.tr(PrjLocaleKeys.transaction_category),
      ]);
      final lookup = fields.apply(
        'Ghi chi 85000',
        const AssistantRequest(action: 'lookup'),
        catalog,
      );
      expect(lookup.action, 'lookup');
      expect(lookup.amount, isNull);
    },
  );

  setUpAll(() async {
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(
      locale,
      translations: Translations({
        ...strings!,
        ...CcMfTranslations.mapLocales['vi']!,
        'test_food': 'Ăn uống',
      }),
    );
  });

  testWidgets('Fresh chat shows a small avatar and guided input before saving', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    final avatar = MemoryImage(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      ),
    );
    await tester.pumpWidget(
      _chat(theme: createLightTheme(), initialAvatar: avatar),
    );
    await tester.pumpAndSettle();
    final image = find.image(avatar);
    expect(tester.getSize(image).width, lessThan(60));
    expect(tester.getCenter(image).dy, lessThan(180));
    expect(find.byType(AssistantVerifiedResult), findsNothing);
    expect(find.text('Ghi khoản chi?'), findsOneWidget);
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).minLines, 2);
    await tester.tap(find.text('Ghi khoản chi'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Ghi chi ');
    await tester.enterText(field, _draft);
    await tester.pumpAndSettle();
    expect(find.byTooltip(_confirm), findsOneWidget);
    expect(find.byType(AssistantVerifiedResult), findsNothing);
  });

  for (final window in CcReferenceWindows.all) {
    testWidgets('I05 fits ${window.name} at large text size', (tester) async {
      setTestDevice(tester, window);
      await tester.pumpWidget(
        _chat(theme: createDarkTheme(AppStyle.pop), textScale: 1.6),
      );
      final field = find.byType(TextField);
      await tester.enterText(field, _draft);
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsNothing);
      expect(tester.widget<TextField>(field).minLines, 2);
      expect(find.byTooltip(_confirm), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final style in AppStyle.values) {
    for (final brightness in Brightness.values) {
      testWidgets('I05 toolbar and result use $style / $brightness', (
        tester,
      ) async {
        setTestDevice(tester, CcReferenceWindows.phone);
        await tester.pumpWidget(
          _chat(
            theme: brightness == Brightness.dark
                ? createDarkTheme(style)
                : createLightTheme(style),
          ),
        );
        await tester.enterText(find.byType(TextField), _draft);
        await tester.pumpAndSettle();

        expect(find.text('Đã ghi và xác minh'), findsOneWidget);
        expect(find.text('Đủ thông tin'), findsOneWidget);
        final input = tester.getRect(find.byType(TextField));
        final action = tester.getRect(find.byTooltip(_confirm));
        expect(action.bottom, lessThanOrEqualTo(input.top));
        for (final key in [
          CcMfLocaleKeys.assistant_camera,
          CcMfLocaleKeys.assistant_gallery,
          CcMfLocaleKeys.assistant_mic,
        ]) {
          final tool = tester.getRect(find.byTooltip(el.tr(key)));
          expect(tool.center.dy, action.center.dy);
          expect(tool.right, lessThanOrEqualTo(action.left));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Composer stays fixed while questions and suggestions change', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    await tester.pumpWidget(_chat(theme: createLightTheme()));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    final initialInput = tester.getRect(field);
    final send = el.tr(CcMfLocaleKeys.assistant_send);
    final initialSend = tester.getCenter(find.byTooltip(send));
    for (final text in [
      'Ghi khoản chi số tiền là',
      'Ghi khoản chi số tiền là 85k',
      'Ghi khoản chi số tiền là 85k, danh mục: Ăn uống',
      _draft,
      'Ghi khoản chi số tiền là',
      '',
    ]) {
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
      expect(tester.getRect(field), initialInput);
      final action = find.byTooltip(text == _draft ? _confirm : send);
      expect(tester.getCenter(action), initialSend);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Change wallet opens the standard picker frame', (tester) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    await tester.pumpWidget(_chat(theme: createLightTheme()));
    await tester.enterText(find.byType(TextField), _draft);
    await tester.pumpAndSettle();
    await tester.tap(find.text(el.tr(PrjLocaleKeys.assistant_edit_wallet)));
    await tester.pumpAndSettle();
    expect(find.byType(CcPickerSheetFrame), findsOneWidget);
    await tester.tap(find.text(el.tr(PrjLocaleKeys.wallet_cash)).last);
    await tester.pumpAndSettle();
    expect(find.byType(CcPickerSheetFrame), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      _draft,
    );
  });

  testWidgets('I05 only submits when pressed and stops in the same slot', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    final theme = createLightTheme();
    var stopCount = 0;
    String? sent;
    Widget page({String? stage}) => _chat(
      theme: theme,
      stage: stage,
      onStop: () => stopCount++,
      onSend: (text, _) async {
        sent = text;
        return false;
      },
    );
    await tester.pumpWidget(page());
    await tester.enterText(find.byType(TextField), _draft);
    await tester.pumpAndSettle();
    final note = find.text(el.tr(PrjLocaleKeys.assistant_edit_note));
    await tester.drag(find.byType(ActionChip).first, const Offset(-240, 0));
    await tester.pumpAndSettle();
    await tester.tap(note);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      endsWith('Ghi chú: '),
    );
    expect(sent, isNull);
    await tester.enterText(find.byType(TextField), _draft);
    await tester.pumpAndSettle();
    final send = find.byTooltip(_confirm);
    final slot = tester.getCenter(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(sent, _draft);

    await tester.pumpWidget(page(stage: 'Đang đối chiếu sổ…'));
    await tester.pump();
    final stop = find.byTooltip(_stop);
    expect(tester.getCenter(stop), slot);
    await tester.tap(stop);
    expect(stopCount, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      _draft,
    );
  });
}

Widget _chat({
  required ThemeData theme,
  ImageProvider<Object>? initialAvatar,
  String? stage,
  VoidCallback? onStop,
  Future<bool> Function(String, CcAiImage?)? onSend,
  double textScale = 1,
}) {
  final now = DateTime(2026, 12, 16);
  final catalog = AssistantCatalog(
    [
      WalletEntity(
        id: 'cash',
        name: 'Tiền mặt',
        balance: 90000,
        iconCode: 0,
        type: WalletType.cash,
        createdAt: now,
        updatedAt: now,
      ),
    ],
    const [
      CategoryEntity(
        id: 'food',
        nameKey: 'test_food',
        iconCode: 0,
        groupId: 'daily',
      ),
    ],
  );
  return MaterialApp(
    theme: theme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: CcAssistantPage(
      title: 'Trợ lý Sổ Sách Xịn',
      intro: 'Bạn muốn ghi hay kiểm tra khoản nào trong sổ?',
      artwork: initialAvatar,
      speech: _UnusedSpeech(),
      hasFloatingNavigation: true,
      state: CcAssistantViewState(
        progress: stage,
        messages: initialAvatar != null
            ? const []
            : [
                const CcAssistantMessage(
                  'Ghi chi 85.000 đ ăn trưa',
                  hasUser: true,
                ),
                CcAssistantMessage(
                  'Đã ghi 85.000 đ',
                  content: AssistantVerifiedResult(
                    transaction: TransactionEntity(
                      id: 'lunch',
                      type: TransactionType.expense,
                      amount: 85000,
                      date: now,
                      category: 'Ăn uống',
                      walletId: 'cash',
                      note: 'ăn trưa',
                    ),
                    walletName: 'Tiền mặt',
                    onView: () {},
                  ),
                ),
              ],
      ),
      onSend: onSend ?? (_, _) async => true,
      composerOptions: CcAssistantComposerOptions(
        gradient: const LinearGradient(
          colors: [
            PrjColors.assistantComposerStart,
            PrjColors.assistantComposerEnd,
          ],
        ),
        foreground: PrjColors.onAssistantComposer,
        confirmLabel: _confirm,
        stopLabel: _stop,
        onStop: onStop,
        describeDraft: FinancialAssistantDraftSuggestions(catalog, const [
          (label: 'Ghi khoản chi', prompt: 'Ghi chi '),
        ]).describe,
      ),
    ),
  );
}

class _UnusedSpeech extends Fake implements CcSpeechRecognizer {}
