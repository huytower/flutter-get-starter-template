import 'package:domain_features/core/quick_entry/quick_entry_availability.dart';
import 'package:domain_features/core/quick_entry/quick_entry_locale_registry.dart';
import 'package:domain_features/core/quick_entry/quick_entry_speech_locale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuickEntryLocaleRegistry.supportsLocalParsing', () {
    test('reads Vietnamese and English text in đồng', () {
      for (final language in ['vi', 'en', 'VI']) {
        expect(
          QuickEntryLocaleRegistry.supportsLocalParsing(
            languageCode: language,
            currencyCode: 'vnd',
          ),
          isTrue,
          reason: language,
        );
      }
    });

    test('stays out of other currencies and languages', () {
      for (final (language, currency) in [
        ('en', 'USD'),
        ('vi', 'EUR'),
        ('ko', 'KRW'),
        ('ja', 'JPY'),
        ('zh', 'CNY'),
        ('ko', 'VND'),
      ]) {
        expect(
          QuickEntryLocaleRegistry.supportsLocalParsing(
            languageCode: language,
            currencyCode: currency,
          ),
          isFalse,
          reason: '$language/$currency',
        );
      }
    });
  });

  group('QuickEntryAvailability.isOffered', () {
    test('everywhere the cloud AI is on', () {
      for (final (language, currency) in [
        ('en', 'USD'),
        ('ko', 'KRW'),
        ('ja', 'JPY'),
        ('zh', 'CNY'),
        ('vi', 'VND'),
      ]) {
        expect(
          QuickEntryAvailability.isOffered(
            hasCloudEnabled: true,
            languageCode: language,
            currencyCode: currency,
          ),
          isTrue,
          reason: '$language/$currency',
        );
      }
    });

    test('only locally parsed regions while off or still loading', () {
      for (final hasCloudEnabled in [false, null]) {
        expect(
          QuickEntryAvailability.isOffered(
            hasCloudEnabled: hasCloudEnabled,
            languageCode: 'vi',
            currencyCode: 'VND',
          ),
          isTrue,
        );
        expect(
          QuickEntryAvailability.isOffered(
            hasCloudEnabled: hasCloudEnabled,
            languageCode: 'en',
            currencyCode: 'USD',
          ),
          isFalse,
        );
      }
    });
  });

  group('QuickEntrySpeechLocale.pick', () {
    test('prefers the regional variant of the app language', () {
      expect(
        QuickEntrySpeechLocale.pick(
          languageCode: 'ko',
          available: const ['en-US', 'ko-KR', 'ja-JP'],
        ),
        'ko-KR',
      );
      expect(
        QuickEntrySpeechLocale.pick(
          languageCode: 'zh',
          available: const ['zh_TW', 'zh_CN'],
        ),
        'zh_CN',
      );
    });

    test('falls back to another variant, then to the device default', () {
      expect(
        QuickEntrySpeechLocale.pick(
          languageCode: 'en',
          available: const ['en_GB', 'vi_VN'],
        ),
        'en_GB',
      );
      expect(
        QuickEntrySpeechLocale.pick(
          languageCode: 'ja',
          available: const ['en_US'],
        ),
        isNull,
      );
      expect(
        QuickEntrySpeechLocale.pick(languageCode: null, available: const []),
        isNull,
      );
    });

    test('tries the preferred variant when the list is unknown', () {
      expect(
        QuickEntrySpeechLocale.pick(languageCode: 'vi', available: const []),
        'vi_VN',
      );
    });
  });
}
