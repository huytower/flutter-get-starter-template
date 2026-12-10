import 'package:flutter/material.dart';

/// Where the user's theme mode is kept between launches. [ThemeProvider] is
/// its only caller; the App Shell supplies the implementation (device-local
/// storage, never synced).
abstract interface class ThemeModeStore {
  /// The saved mode, light or dark; light when the user never chose one.
  ThemeMode read();

  /// Saves [mode].
  Future<void> write(ThemeMode mode);
}
