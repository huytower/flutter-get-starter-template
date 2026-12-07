import 'package:flutter/material.dart';

import '../../core/preference/theme_mode_store.dart';

/// The single owner of the app's theme mode: the App Shell's `MaterialApp`
/// reads [themeMode], and every screen that changes it (Profile) calls
/// [setThemeMode]. Nothing else stores or mirrors the mode.
///
/// [ThemeMode.system] follows the device's brightness, including changes
/// while the app runs (`MaterialApp` handles that itself), so there is no
/// separate "follow system" flag.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._store) : _themeMode = _store.read();

  final ThemeModeStore _store;
  ThemeMode _themeMode;

  /// The user's choice: system, light or dark.
  ThemeMode get themeMode => _themeMode;

  /// Applies [mode] at once and saves it.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _store.write(mode);
  }
}

/// Extension for accessing theme-related properties from BuildContext
extension ThemeUtils on BuildContext {
  /// Gets the current theme's color scheme
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Gets the current text theme
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// Gets the current brightness (light/dark)
  Brightness get brightness => Theme.of(this).brightness;
}
