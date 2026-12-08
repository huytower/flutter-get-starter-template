import 'package:flutter/material.dart';

import '../../core/preference/app_style.dart';
import '../../core/preference/app_style_store.dart';
import '../../core/preference/theme_mode_store.dart';

/// The single owner of the app's theme mode: the App Shell's `MaterialApp`
/// reads [themeMode], and every screen that changes it (Profile) calls
/// [setThemeMode]. Nothing else stores or mirrors the mode.
///
/// [ThemeMode.system] follows the device's brightness, including changes
/// while the app runs (`MaterialApp` handles that itself), so there is no
/// separate "follow system" flag.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._store, this._styleStore)
    : _themeMode = _store.read(),
      _style = _styleStore.read();

  final ThemeModeStore _store;
  final AppStyleStore _styleStore;
  AppStyle _style;
  ThemeMode _themeMode;

  /// The user's choice: system, light or dark.
  ThemeMode get themeMode => _themeMode;

  /// The visual style (Standard or Pop), independent of [themeMode].
  AppStyle get style => _style;

  Future<void> setStyle(AppStyle style) async {
    if (style == _style) return;
    _style = style;
    notifyListeners();
    await _styleStore.write(style);
  }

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
