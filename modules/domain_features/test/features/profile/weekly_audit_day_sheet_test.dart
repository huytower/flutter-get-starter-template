import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/profile/presentation/helper/profile_sheets.dart';
// Loads the real strings without the EasyLocalization widget and its storage.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

// The weekly audit day: stored as 0 = Monday ... 6 = Sunday.
void main() {
  int? picked;
  var hasClosed = false;

  Future<void> speak(String code) async {
    final strings = await const CodegenLoader().load('', Locale(code));
    Localization.load(Locale(code), translations: Translations(strings!));
  }

  Future<void> open(
    WidgetTester tester,
    int current, {
    String language = 'vi',
    Size window = const Size(400, 900),
  }) async {
    await speak(language);
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    picked = null;
    hasClosed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                picked = await ProfileSheets.weeklyAuditDay(context, current);
                hasClosed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> select(WidgetTester tester) async {
    await tester.tap(find.text('Chọn'));
    await tester.pumpAndSettle();
  }

  double offCentre(WidgetTester tester, String day) =>
      tester.getCenter(find.text(day)).dx -
      tester.getCenter(find.byType(CcHorizontalWheel)).dx;

  testWidgets('one wheel, opened on the saved day', (tester) async {
    await open(tester, 6);

    expect(find.byType(CcHorizontalWheel), findsOneWidget);
    expect(offCentre(tester, 'Chủ Nhật'), closeTo(0, 0.5));
    await select(tester);
    expect(picked, 6);
  });

  testWidgets('highlighted: title, explanation, icon and orange selection', (
    tester,
  ) async {
    await open(tester, 6);

    expect(find.byType(CcSpotlightSheetFrame), findsOneWidget);
    expect(
      find.text('Ngày kiểm tra hàng tuần', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('cuối chu kỳ chi tiêu', findRichText: true),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
    final scheme = Theme.of(
      tester.element(find.byType(CcHorizontalWheel)),
    ).colorScheme;
    expect(
      tester.widget<Text>(find.text('Chủ Nhật')).style?.color,
      scheme.spotlightText,
    );
  });

  testWidgets('a neighbour can be tapped, then selected', (tester) async {
    await open(tester, 0);
    expect(offCentre(tester, 'Thứ Hai'), closeTo(0, 0.5));

    await tester.tap(find.text('Thứ Ba'));
    await tester.pumpAndSettle();
    await select(tester);

    expect(picked, 1);
  });

  testWidgets('dismissing picks nothing', (tester) async {
    await open(tester, 2);

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();

    expect(hasClosed, isTrue);
    expect(picked, isNull);
  });

  testWidgets('every language fits the smallest phone', (tester) async {
    const wednesday = {
      'en': 'Wed',
      'vi': 'Thứ Tư',
      'ja': '水',
      'ko': '수',
      'zh': '周三',
    };
    for (final MapEntry(key: language, value: name) in wednesday.entries) {
      await open(tester, 2, language: language, window: const Size(320, 640));

      expect(offCentre(tester, name), closeTo(0, 0.5), reason: language);
      expect(tester.takeException(), isNull, reason: language);

      await tester.tapAt(const Offset(160, 10));
      await tester.pumpAndSettle();
    }
  });
}
