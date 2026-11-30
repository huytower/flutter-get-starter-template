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

// The birth year rules: ages 10–70, 25 years old until one is set.
void main() {
  final thisYear = DateTime.now().year;
  int? picked;
  var hasClosed = false;

  setUpAll(() async {
    const locale = Locale('vi');
    final strings = await const CodegenLoader().load('', locale);
    Localization.load(locale, translations: Translations(strings!));
  });

  Future<void> open(WidgetTester tester, int? current) async {
    tester.view.physicalSize = const Size(400, 900);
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
                picked = await ProfileSheets.birthYear(context, current);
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

  double offCentre(WidgetTester tester, int year) =>
      tester.getCenter(find.text('$year')).dx -
      tester.getCenter(find.byType(CcHorizontalWheel)).dx;

  testWidgets('not set: opens on 25 years ago', (tester) async {
    await open(tester, null);

    expect(offCentre(tester, thisYear - 25), closeTo(0, 0.5));
    await select(tester);
    expect(picked, thisYear - 25);
  });

  testWidgets('highlighted: title, explanation, icon and orange selection', (
    tester,
  ) async {
    await open(tester, 1990);

    expect(find.byType(CcSpotlightSheetFrame), findsOneWidget);
    expect(find.text('Năm sinh', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('năm sinh thực tế', findRichText: true),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.cake_rounded), findsOneWidget);
    final scheme = Theme.of(
      tester.element(find.byType(CcHorizontalWheel)),
    ).colorScheme;
    expect(
      tester.widget<Text>(find.text('1990')).style?.color,
      scheme.spotlightText,
    );
  });

  testWidgets('set: opens on the saved year', (tester) async {
    await open(tester, 1990);

    expect(offCentre(tester, 1990), closeTo(0, 0.5));
    await select(tester);
    expect(picked, 1990);
  });

  testWidgets('a year outside ages 10–70 opens on the nearest limit', (
    tester,
  ) async {
    await open(tester, 1900);
    await select(tester);
    expect(picked, thisYear - 70);

    await open(tester, thisYear);
    await select(tester);
    expect(picked, thisYear - 10);
  });

  testWidgets('a neighbour can be tapped, then selected', (tester) async {
    await open(tester, 1990);

    await tester.tap(find.text('1991'));
    await tester.pumpAndSettle();
    await select(tester);

    expect(picked, 1991);
  });

  testWidgets('dismissing picks nothing', (tester) async {
    await open(tester, 1990);

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();

    expect(hasClosed, isTrue);
    expect(picked, isNull);
  });
}
