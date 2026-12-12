import 'dart:convert';
import 'dart:io';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/helper/date_wheel_labels.dart';
import 'package:domain_features/core/presentation/helper/transaction_form_helpers.dart';
// Loads the real strings without the EasyLocalization widget and its storage.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

Future<void> _speak(String code) async {
  final locale = Locale(code);
  final strings = await const CodegenLoader().load('', locale);
  Localization.load(locale, translations: Translations(strings!));
}

void main() {
  const languages = ['en', 'vi', 'ja', 'ko', 'zh'];
  final date = DateTime(2026, 11, 30);

  test('the labels follow the language', () async {
    const expected = {
      'en': ('Nov', 'Nov 30, 2026'),
      'vi': ('Th 11', '30 tháng 11, 2026'),
      'ja': ('11月', '2026年11月30日'),
      'ko': ('11월', '2026년 11월 30일'),
      'zh': ('11月', '2026年11月30日'),
    };
    for (final code in languages) {
      await _speak(code);
      expect(
        (DateWheelLabels.month(11), DateWheelLabels.title(date)),
        expected[code],
        reason: code,
      );
    }
  });

  // The app reads the Dart maps, not the JSON files.
  test('the runtime strings match the translation files', () async {
    const keys = [
      'select',
      'month_short_names',
      'date_long',
      'date_out_of_range',
    ];
    for (final code in languages) {
      final file = File('../message/assets/translations/$code.json');
      final json = jsonDecode(file.readAsStringSync()) as Map;
      final map = await const CodegenLoader().load('', Locale(code));
      for (final key in keys) {
        expect(
          (map!['common'] as Map)[key],
          (json['common'] as Map)[key],
          reason: '$code common.$key',
        );
      }
    }
  });

  group('pickDate', () {
    DateTime? picked;

    Future<void> open(
      WidgetTester tester,
      DateTime initial, {
      DateTime? firstDate,
      DateTime? lastDate,
      bool hasFutureDates = false,
    }) async {
      await _speak('vi');
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      picked = null;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    picked = await TransactionFormHelpers.pickDate(
                      context,
                      initial,
                      firstDate: firstDate,
                      lastDate: lastDate,
                      hasFutureDates: hasFutureDates,
                    ),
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

    testWidgets('wheels match year span; the picked day is returned', (
      tester,
    ) async {
      final now = DateTime.now();
      final today = DateUtils.dateOnly(now);
      final first = DateTime(now.year, now.month - 3, now.day);
      final expectedWheels = first.year == now.year ? 2 : 3;
      await open(tester, today);

      expect(find.byType(CcHorizontalWheel), findsNWidgets(expectedWheels));
      expect(find.byType(CcDatePickerSheet), findsNothing);
      await select(tester);

      expect(picked, today);
    });

    testWidgets('an entry date older than three months moves to the limit', (
      tester,
    ) async {
      final now = DateTime.now();
      await open(tester, DateTime(now.year - 2));
      await select(tester);

      final month = DateTime(now.year, now.month - 3);
      final days = DateUtils.getDaysInMonth(month.year, month.month);
      expect(picked, DateTime(month.year, month.month, now.day.clamp(1, days)));
    });

    testWidgets('an entry can confirm a date ten days ahead', (tester) async {
      final now = DateTime.now();
      final futureDate = DateTime(now.year, now.month, now.day + 10);
      await open(tester, futureDate, hasFutureDates: true);
      await select(tester);
      expect(picked, futureDate);
    });

    testWidgets('a due date range reaches into the future', (tester) async {
      final initial = DateTime(2030, 3, 15);
      await open(
        tester,
        initial,
        firstDate: DateTime(2026, 11, 30),
        lastDate: DateTime(2056, 12, 31),
      );

      expect(find.text('15 tháng 3, 2030', findRichText: true), findsOneWidget);
      await select(tester);

      expect(picked, initial);
    });
  });
}
