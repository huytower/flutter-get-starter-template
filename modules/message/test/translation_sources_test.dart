import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:message/prj_locale_keys.dart';

void main() {
  for (final locale in ['en', 'vi', 'ko', 'ja', 'zh']) {
    test('$locale JSON matches runtime translations', () {
      expect(
        CodegenLoader.mapLocales[locale],
        jsonDecode(File('assets/translations/$locale.json').readAsStringSync()),
      );
    });
  }
}
