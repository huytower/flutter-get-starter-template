import 'dart:convert';

import 'package:cc_micro_features/export_micro_features.dart';
import 'package:cc_micro_features/features/assistant/presentation/widgets/cc_assistant_guided_composer.dart';
import 'package:cc_sdk/export_cc_sdk.dart' show CcAiImage, CcSpeechRecognizer;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart'
    show
        CcReferenceWindows,
        CcPaddingParams,
        CcContextExtension,
        ResponsiveExtension,
        CcPickerSheetFrame,
        CcQuickValueChips,
        CcOptionTile;
import 'package:domain_features/core/constant/currency_constants.dart';
import 'package:domain_features/core/currency/money_formatter.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_catalog.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_explicit_fields.dart';
import 'package:domain_features/features/financial_assistant/domain/entities/assistant_request.dart';
import 'package:domain_features/features/financial_assistant/presentation/widgets/assistant_duplicate_actions.dart';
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

  for (final brightness in Brightness.values) {
    for (final type in [TransactionType.expense, TransactionType.income]) {
      testWidgets(
        'result metadata is right aligned and uses semantic colors for $type / $brightness',
        (tester) async {
          setTestDevice(tester, CcReferenceWindows.phone);
          await tester.pumpWidget(
            _chat(
              theme: brightness == Brightness.dark
                  ? createDarkTheme()
                  : createLightTheme(),
              transactionType: type,
            ),
          );
          await tester.pumpAndSettle();
          final result = find.byType(AssistantVerifiedResult);
          final context = tester.element(result);
          final secondary = context.ccColorScheme.onSurfaceVariant.withValues(
            alpha: 0.75,
          );
          final amount = find.descendant(
            of: result,
            matching: find.textContaining(
              type == TransactionType.expense ? '−' : '+',
            ),
          );
          expect(
            tester.widget<Text>(amount).style!.color,
            type == TransactionType.expense
                ? context.expenseAccent
                : context.incomeAccent,
          );
          final view = find.descendant(
            of: result,
            matching: find.byTooltip('Xem giao dịch'),
          );
          final wallet = find.descendant(
            of: result,
            matching: find.text('Ví Tiền mặt'),
          );
          final category = find.descendant(
            of: result,
            matching: find.text('Ăn uống'),
          );
          expect(view, findsOneWidget);
          expect(find.text('Xem giao dịch'), findsNothing);
          expect(tester.widget<Text>(wallet).style!.color, secondary);
          expect(tester.widget<Text>(category).style!.color, secondary);
          expect(
            tester.getRect(wallet).right,
            lessThanOrEqualTo(tester.getRect(result).right + 1),
          );
          expect(
            tester.getCenter(wallet).dy,
            closeTo(tester.getCenter(category).dy, 1),
          );
          expect(
            tester.getRect(wallet).top,
            greaterThan(tester.getRect(amount).bottom),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'compact result keeps action, datetime and left/right metadata without notes',
    (tester) async {
      setTestDevice(tester, CcReferenceWindows.phone);
      var opened = false;
      await tester.pumpWidget(
        _chat(
          theme: createLightTheme(),
          transactionDate: DateTime.now(),
          onView: () => opened = true,
        ),
      );
      await tester.pumpAndSettle();
      final result = find.byType(AssistantVerifiedResult);
      final amount = find.descendant(
        of: result,
        matching: find.textContaining('−'),
      );
      final view = find.descendant(
        of: result,
        matching: find.byTooltip('Xem giao dịch'),
      );
      expect(find.text('Đã ghi và xác minh'), findsNothing);
      expect(
        find.textContaining(el.DateFormat.yMd().format(DateTime.now())),
        findsNothing,
      );
      expect(
        find.descendant(of: result, matching: find.textContaining('Hôm nay')),
        findsNothing,
      );
      expect(
        find.descendant(of: result, matching: find.textContaining('ăn trưa')),
        findsNothing,
      );
      expect(
        (tester.getCenter(amount).dy - tester.getCenter(view).dy).abs(),
        lessThan(2),
      );
      expect(
        tester.getCenter(view).dx,
        greaterThan(tester.getCenter(amount).dx),
      );
      await tester.tap(view);
      expect(opened, isTrue);
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await tester.pumpWidget(
        _chat(theme: createLightTheme(), transactionDate: yesterday),
      );
      await tester.pumpAndSettle();
      final date = find.text(el.DateFormat.yMd().add_Hm().format(yesterday));
      expect(date, findsOneWidget);
      final category = find.descendant(
        of: result,
        matching: find.text('Ăn uống'),
      );
      expect(
        tester.getRect(category).left,
        closeTo(tester.getRect(result).left + 24, 24),
      );
      expect(
        tester.getRect(date).right,
        closeTo(tester.getRect(result).right, 1),
      );
      expect(
        tester.getCenter(date).dy,
        closeTo(tester.getCenter(category).dy, 1),
      );
      final context = tester.element(result);
      final list = find.ancestor(of: result, matching: find.byType(ListView));
      expect(
        tester.getSize(result).width,
        closeTo(
          (tester.getSize(list).width -
                      context.respPadding(CcPaddingParams.SPACE_SM) * 2) *
                  0.924 -
              context.respPadding(CcPaddingParams.SPACE_MD) * 2,
          1,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('suspect card has compact actions and hides its note', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    var recorded = 0;
    var cancelled = 0;
    await tester.pumpWidget(
      _chat(
        theme: createLightTheme(),
        hasDuplicate: true,
        onRecord: () => recorded++,
        onCancel: () => cancelled++,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nghi trùng'), findsOneWidget);
    final result = find.byType(AssistantVerifiedResult);
    expect(
      find.descendant(of: result, matching: find.textContaining('ăn trưa')),
      findsNothing,
    );
    final resultWidth = tester.getSize(result).width;
    final record = find.widgetWithText(FilledButton, 'Vẫn ghi');
    final cancel = find.widgetWithText(OutlinedButton, 'Hủy bỏ');
    expect(tester.getSize(record).width, lessThan(resultWidth));
    expect(tester.getSize(cancel).width, lessThan(resultWidth));
    await tester.tap(record);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    expect(recorded, 1);
    expect(cancelled, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance chat has no camera or gallery and keeps dictation', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    await tester.pumpWidget(_chat(theme: createLightTheme()));
    await tester.pumpAndSettle();
    expect(
      find.byTooltip(el.tr(CcMfLocaleKeys.assistant_camera)),
      findsNothing,
    );
    expect(
      find.byTooltip(el.tr(CcMfLocaleKeys.assistant_gallery)),
      findsNothing,
    );
    expect(find.byTooltip(el.tr(CcMfLocaleKeys.assistant_mic)), findsOneWidget);
  });

  testWidgets(
    'suggestion strokes reuse expense and income colors at half opacity',
    (tester) async {
      setTestDevice(tester, CcReferenceWindows.phone);
      await tester.pumpWidget(_chat(theme: createLightTheme()));
      await tester.pumpAndSettle();
      for (final (label, color) in [
        ('Ghi khoản chi', PrjColors.expenseAccent),
        ('Ghi khoản thu', PrjColors.incomeAccent),
      ]) {
        final chip = tester.widget<ActionChip>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(ActionChip),
          ),
        );
        expect(chip.side!.width, 0.5);
        expect(chip.side!.color, color.withValues(alpha: 0.5));
      }
    },
  );

  testWidgets(
    'composer reaches both edges and the bottom while respecting the keyboard',
    (tester) async {
      const window = CcReferenceWindows.phone;
      setTestDevice(tester, window);
      await tester.pumpWidget(_chat(theme: createLightTheme()));
      await tester.pumpAndSettle();
      final composer = find.byType(CcAssistantGuidedComposer);
      expect(tester.getRect(composer).left, 0);
      expect(tester.getRect(composer).right, window.size.width);
      expect(tester.getRect(composer).bottom, window.size.height);
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      tester.view.padding = FakeViewPadding(top: window.padding.top * 2);
      await tester.pumpAndSettle();
      expect(tester.getRect(composer).bottom, window.size.height - 300);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Fresh chat has no avatar and starts with a single-line input', (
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
    expect(image, findsNothing);
    expect(find.byType(AssistantVerifiedResult), findsNothing);
    expect(find.text('Ghi khoản chi?'), findsOneWidget);
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).minLines, 1);
    await tester.tap(find.text('Ghi khoản chi'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Ghi chi ');
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(field, _draft);
    await tester.pumpAndSettle();
    expect(find.byTooltip(_confirm), findsOneWidget);
    expect(find.byType(AssistantVerifiedResult), findsNothing);
  });

  for (final window in CcReferenceWindows.all) {
    testWidgets('I05 fits ${window.name} at large text size', (tester) async {
      setTestDevice(tester, window);
      await tester.pumpWidget(
        _chat(
          theme: createDarkTheme(AppStyle.pop),
          textScale: 1.6,
          hasDuplicate: true,
        ),
      );
      final field = find.byType(TextField);
      await tester.enterText(field, _draft);
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsNothing);
      expect(tester.widget<TextField>(field).minLines, 1);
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

        expect(find.text('Đã ghi và xác minh'), findsNothing);

        expect(find.text('Xem giao dịch'), findsNothing);
        expect(find.byTooltip('Xem giao dịch'), findsOneWidget);
        expect(find.text('Đủ thông tin'), findsOneWidget);
        final input = tester.getRect(find.byType(TextField));
        final action = tester.getRect(find.byTooltip(_confirm));
        expect(action.bottom, lessThanOrEqualTo(input.top));
        for (final key in [CcMfLocaleKeys.assistant_mic]) {
          final tool = tester.getRect(find.byTooltip(el.tr(key)));
          expect(tool.center.dy, action.center.dy);
          expect(tool.right, lessThanOrEqualTo(action.left));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'Composer grows only when text wraps and returns to one line when cleared',
    (tester) async {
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
        expect(
          tester.getRect(field).height,
          inInclusiveRange(initialInput.height, initialInput.height + 60),
        );
        if (text.isEmpty)
          expect(tester.getRect(field).height, initialInput.height);
        final action = find.byTooltip(text == _draft ? _confirm : send);
        expect(tester.getCenter(action).dx, initialSend.dx);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Quick amount fills the draft without sending and keeps its bottom edge',
    (tester) async {
      setTestDevice(tester, CcReferenceWindows.phone);
      String? sent;
      await tester.pumpWidget(
        _chat(
          theme: createLightTheme(),
          onSend: (text, _) async {
            sent = text;
            return true;
          },
        ),
      );
      final field = find.byType(TextField);
      await tester.enterText(field, 'Ghi khoản chi số tiền là');
      await tester.pumpAndSettle();
      final input = tester.getRect(field);
      final finder = find.byType(CcQuickValueChips<CcAssistantDraftSuggestion>);
      final chips = tester
          .widget<CcQuickValueChips<CcAssistantDraftSuggestion>>(finder);
      expect(chips.items, isNotEmpty);
      await tester.tap(find.byKey(ValueKey('chip_${chips.items.first.value}')));
      await tester.pumpAndSettle();
      expect(sent, isNull);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Ghi khoản chi số tiền là ${chips.items.first.label}',
      );
      expect(find.text('Danh mục?'), findsOneWidget);
      expect(finder, findsNothing);
      expect(tester.getRect(field).bottom, input.bottom);
      expect(tester.getRect(field).width, input.width);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Floating controls do not reserve a clipped header strip', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    await tester.pumpWidget(_chat(theme: createLightTheme()));
    await tester.pumpAndSettle();
    final list = find
        .byWidgetPredicate(
          (widget) =>
              widget is ListView && widget.scrollDirection == Axis.vertical,
        )
        .first;
    final back = find.byTooltip('Back');
    expect(tester.getRect(list).top, lessThan(tester.getRect(back).bottom));
  });

  testWidgets('Processing status is centered inside the toolbar', (
    tester,
  ) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    const stage = 'Đang đọc yêu cầu...';
    await tester.pumpWidget(
      _chat(theme: createLightTheme(), stage: stage, onStop: () {}),
    );
    await tester.pump();
    final stop = tester.getRect(find.byTooltip(_stop));
    final label = tester.getRect(find.text(stage));
    expect(label.top, greaterThan(stop.top));
    expect(label.bottom, lessThan(stop.bottom));
    expect(label.left, greaterThan(35));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'Wallet details expand, insufficient choices are disabled, and one eligible wallet autofills',
    (tester) async {
      setTestDevice(tester, CcReferenceWindows.phone);
      final now = DateTime.now();
      WalletEntity wallet(String id, String name, String type) => WalletEntity(
        id: id,
        name: name,
        balance: 0,
        iconCode: 0,
        type: type,
        createdAt: now,
        updatedAt: now,
      );
      final wallets = [
        wallet('cash', '', WalletType.cash),
        wallet('bank', 'VCB salary', WalletType.bank),
        wallet('third', 'Other', WalletType.bank),
      ];
      AssistantCatalog catalog(int count) => AssistantCatalog(
        wallets.take(count).toList(),
        const [
          CategoryEntity(
            id: 'food',
            nameKey: 'test_food',
            iconCode: 0,
            groupId: 'daily',
          ),
        ],
        balances: {'cash': 20000, 'bank': 300000, 'third': 300000},
        spendable: {'cash': 20000, 'bank': 300000, 'third': 300000},
        balanceCurrency: CurrencyConstants.currentPrimaryCurrency,
      );
      await tester.pumpWidget(
        _chat(theme: createLightTheme(), catalogOverride: catalog(3)),
      );
      final field = find.byType(TextField);
      final text = 'Ghi chi 150K, danh mục: ${el.tr('test_food')}';
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
      final input = tester.getRect(field);
      final cash = find.text(el.tr(PrjLocaleKeys.wallet_cash));
      final cashButton = find
          .ancestor(of: cash, matching: find.byType(TextButton))
          .first;
      expect(tester.widget<TextButton>(cashButton).onPressed, isNull);
      final expand = MaterialLocalizations.of(
        tester.element(field),
      ).collapsedIconTapHint;
      await tester.tap(find.byTooltip(expand).first);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('${el.tr(PrjLocaleKeys.wallet_cash)} · '),
        findsOneWidget,
      );
      expect(tester.getRect(field), input);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _chat(theme: createLightTheme(), catalogOverride: catalog(2)),
      );
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).controller!.text,
        contains('VCB salary'),
      );
      expect(find.byTooltip(_confirm), findsOneWidget);
      await tester.tap(find.text(el.tr(PrjLocaleKeys.assistant_edit_wallet)));
      await tester.pumpAndSettle();
      final options = tester
          .widgetList<CcOptionTile>(find.byType(CcOptionTile))
          .toList();
      expect(options.length, 2);
      expect(options.first.leading, isNotNull);
      expect(options.first.title, el.tr(PrjLocaleKeys.wallet_cash));
      expect(
        options.first.trailingText,
        MoneyFormatter.formatWithSymbol(
          20000,
          currencyCode: wallets.first.currencyCode,
        ),
      );
      expect(options.first.onTap, isNull);
      expect(options.last.title, 'VCB salary');
      expect(options.last.onTap, isNotNull);
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is CcOptionTile && widget.title == 'VCB salary',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CcPickerSheetFrame), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Change wallet opens the standard picker frame', (tester) async {
    setTestDevice(tester, CcReferenceWindows.phone);
    await tester.pumpWidget(_chat(theme: createLightTheme()));
    await tester.enterText(find.byType(TextField), _draft);
    await tester.pumpAndSettle();
    await tester.tap(find.text(el.tr(PrjLocaleKeys.assistant_edit_wallet)));
    await tester.pumpAndSettle();
    expect(find.byType(CcPickerSheetFrame), findsOneWidget);
    final tile = tester.widget<CcOptionTile>(find.byType(CcOptionTile).first);
    expect(tile.leading, isNotNull);
    expect(tile.title, el.tr(PrjLocaleKeys.wallet_cash));
    expect(tile.trailingText, '—');
    await tester.tap(find.byType(CcOptionTile).first);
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
  AssistantCatalog? catalogOverride,
  ImageProvider<Object>? initialAvatar,
  String? stage,
  VoidCallback? onStop,
  Future<bool> Function(String, CcAiImage?)? onSend,
  double textScale = 1,
  DateTime? transactionDate,
  String transactionType = TransactionType.expense,
  VoidCallback? onView,
  bool hasDuplicate = false,
  VoidCallback? onRecord,
  VoidCallback? onCancel,
}) {
  final now = DateTime(2026, 12, 16);
  final catalog =
      catalogOverride ??
      AssistantCatalog(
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
                  widthFactor: 0.924,
                  footer: hasDuplicate
                      ? AssistantDuplicateActions(
                          onRecord: onRecord ?? () {},
                          onCancel: onCancel ?? () {},
                        )
                      : null,
                  content: AssistantVerifiedResult(
                    transaction: TransactionEntity(
                      id: 'lunch',
                      type: transactionType,
                      amount: 85000,
                      date: transactionDate ?? now,
                      category: 'Ăn uống',
                      walletId: 'cash',
                      note: 'ăn trưa',
                    ),
                    walletName: 'Tiền mặt',
                    hasDuplicate: hasDuplicate,
                    onView: onView ?? () {},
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
        hasImageInput: false,
        suggestionColor: (label) => label == 'Ghi khoản chi'
            ? PrjColors.expenseAccent
            : label == 'Ghi khoản thu'
            ? PrjColors.incomeAccent
            : null,
        describeDraft: FinancialAssistantDraftSuggestions(catalog, const [
          (label: 'Ghi khoản chi', prompt: 'Ghi chi '),
          (label: 'Ghi khoản thu', prompt: 'Nhận '),
        ]).describe,
      ),
    ),
  );
}

class _UnusedSpeech extends Fake implements CcSpeechRecognizer {}
