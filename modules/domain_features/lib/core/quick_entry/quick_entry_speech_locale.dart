import 'package:cc_micro_features/export_micro_features.dart'
    show CcAssistantSpeechLocale;

/// Locale selection shared with Assistant dictation.
abstract final class QuickEntrySpeechLocale {
  static String? pick({
    required String? languageCode,
    required List<String> available,
  }) => CcAssistantSpeechLocale.pick(
    languageCode: languageCode,
    available: available,
  );
}
