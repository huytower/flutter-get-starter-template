import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:domain_features/core/ai/ai_fallback_preference_datasource.dart';
import 'package:domain_features/core/ai/ai_quick_entry_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fixed_ai_quick_entry_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('geminiEnabledListenable', () {
    test('is null until read, then loads the stored consent', () async {
      SharedPreferences.setMockInitialValues({'ai_gemini_enabled': true});
      final prefs = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(),
        const CcNoopAppAttestation(),
      );

      final listenable = prefs.geminiEnabledListenable;
      expect(listenable.value, isNull);

      await prefs.hasGeminiEnabled();
      expect(listenable.value, isTrue);
    });

    test('defaults to false (opt-in) when nothing is stored', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(),
        const CcNoopAppAttestation(),
      );

      expect(await prefs.hasGeminiEnabled(), isFalse);
      expect(prefs.geminiEnabledListenable.value, isFalse);
    });

    test('notifies when consent is granted or withdrawn', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(),
        const CcNoopAppAttestation(),
      );
      final seen = <bool?>[];
      prefs.geminiEnabledListenable.addListener(
        () => seen.add(prefs.geminiEnabledListenable.value),
      );

      await prefs.setGeminiEnabled(true);
      await prefs.setGeminiEnabled(false);

      expect(seen, containsAllInOrder(<bool?>[true, false]));
      expect(await prefs.hasGeminiEnabled(), isFalse);
    });
  });

  group('remote policy', () {
    test('applies the remote kill switch and daily cap', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(
          AiQuickEntryConfig(hasCloudEnabled: false, dailyCallLimit: 2),
        ),
        const CcNoopAppAttestation(),
      )..enforceDailyLimit = true;

      expect(prefs.remoteConfigListenable.value, isNull);
      expect(await prefs.hasCloudEnabled(), isFalse);
      expect(prefs.remoteConfigListenable.value?.dailyCallLimit, 2);

      expect(await prefs.tryConsumeDailyCall(), isTrue);
      expect(await prefs.tryConsumeDailyCall(), isTrue);
      expect(await prefs.tryConsumeDailyCall(), isFalse);
    });

    test('keeps the defaults when Remote Config is unreachable', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = AiFallbackPreferenceDataSource(
        const FixedAiQuickEntryConfig(AiQuickEntryConfig(), true),
        const CcNoopAppAttestation(),
      );

      expect(await prefs.hasCloudEnabled(), isTrue);
      expect(
        prefs.dailyCallLimit,
        AiFallbackPreferenceDataSource.defaultDailyCallLimit,
      );
    });
  });
}
