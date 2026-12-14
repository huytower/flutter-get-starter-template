/// Picks the speech recognizer locale for voice quick entry from the app
/// language and the locales the device's recognizer offers.
abstract final class CcAssistantSpeechLocale {
  CcAssistantSpeechLocale._();

  /// The regional variant to prefer for each app language.
  static const Map<String, String> preferredByLanguage = {
    'vi': 'vi_VN',
    'en': 'en_US',
    'ko': 'ko_KR',
    'ja': 'ja_JP',
    'zh': 'zh_CN',
  };

  /// The locale id to listen in, written the way the device lists it; null
  /// lets the recognizer use the device default.
  ///
  /// With [available] empty (unknown) the preferred variant is tried as is.
  /// Otherwise: the preferred variant if offered, else any variant of the
  /// same language (`en_GB` for English), else null.
  static String? pick({
    required String? languageCode,
    required List<String> available,
  }) {
    final language = languageCode?.toLowerCase();
    if (language == null || language.isEmpty) return null;
    final preferred = preferredByLanguage[language];
    if (available.isEmpty) return preferred;

    if (preferred != null) {
      for (final id in available) {
        if (_normalize(id) == _normalize(preferred)) return id;
      }
    }
    for (final id in available) {
      if (_normalize(id).split('_').first == language) return id;
    }
    return null;
  }

  static String _normalize(String id) => id.replaceAll('-', '_').toLowerCase();
}
