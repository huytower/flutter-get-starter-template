import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/prj_locale_keys.dart';

void main() {
  test('Vietnamese daily report label preserves its accents', () {
    expect(
      CodegenLoader.mapLocales['vi']!['report']['daily_detail'],
      'Báo cáo ngày',
    );
  });

  for (final locale in ['en', 'vi', 'ko', 'ja', 'zh']) {
    test('$locale JSON matches runtime translations', () {
      expect(
        CodegenLoader.mapLocales[locale],
        jsonDecode(File('assets/translations/$locale.json').readAsStringSync()),
      );
    });
  }
}
