import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the app has been opened before, so the bottom bar can
/// introduce itself once: on the very first launch it stays fully open, on
/// every later one it opens briefly and settles back to the current tab.
///
/// ```dart
/// final isFirstLaunch = await const NavigationBarIntro().takeFirstLaunch();
/// ```
class NavigationBarIntro {
  const NavigationBarIntro();

  static const String _launchedKey = 'navigation_bar_intro_launched';

  /// True the first time it is called on this device, false ever after. The
  /// launch is recorded at once, so quitting early still counts.
  Future<bool> takeFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_launchedKey) ?? false) return false;
    await prefs.setBool(_launchedKey, true);
    return true;
  }
}
