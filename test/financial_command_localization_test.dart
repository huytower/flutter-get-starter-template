import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

void main() {
  test('financial confirmation JSON and runtime locales agree at the root', () {
    for (final locale in ['en', 'vi']) {
      final source =
          jsonDecode(
                File(
                  'modules/message/assets/translations/$locale.json',
                ).readAsStringSync(),
              )
              as Map;
      final strings = source['financial_commands'] as Map;
      expect(CodegenLoader.mapLocales[locale]!['financial_commands'], strings);
      expect(
        strings.values.every((value) => value is String && value.isNotEmpty),
        isTrue,
      );
      expect(
        strings.containsKey(
          PrjLocaleKeys.financial_commands_currency_locked.split('.').last,
        ),
        isTrue,
      );
      for (final value in source.values.whereType<Map>()) {
        expect(value.containsKey('financial_commands'), isFalse);
      }
    }
  });
}
