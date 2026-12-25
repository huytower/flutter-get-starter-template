import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:message/export_message.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'bootstrap strings match bundled JSON, constants and loader with fallback',
    () {
      const keys = [
        PrjLocaleKeys.storage_bootstrap_title,
        PrjLocaleKeys.storage_bootstrap_retry,
        PrjLocaleKeys.storage_bootstrap_opening_title,
        PrjLocaleKeys.storage_bootstrap_opening,
        PrjLocaleKeys.storage_bootstrap_unavailable,
        PrjLocaleKeys.storage_bootstrap_no_space,
        PrjLocaleKeys.storage_bootstrap_recovery,
        PrjLocaleKeys.storage_bootstrap_unknown,
        PrjLocaleKeys.storage_bootstrap_startup_title,
        PrjLocaleKeys.storage_bootstrap_startup,
      ];
      for (final locale in ['en', 'vi']) {
        final source =
            jsonDecode(
                  File(
                    'modules/message/assets/translations/$locale.json',
                  ).readAsStringSync(),
                )
                as Map;
        final strings = source['storage_bootstrap'] as Map;
        expect(strings.length, keys.length);
        for (final key in keys) {
          final actual = PrjLocalization.bootstrapText(
            key,
            languageCode: locale,
          );
          expect(actual, strings[key.split('.').last]);
          expect(actual, isNot(key));
        }
      }
      for (final locale in ['ja', 'ko', 'zh', 'unknown']) {
        for (final key in keys) {
          expect(
            PrjLocalization.bootstrapText(key, languageCode: locale),
            PrjLocalization.bootstrapText(key, languageCode: 'en'),
          );
        }
      }
    },
  );
}
