import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:theme/export_theme.dart';

/// Keeps the theme mode in the device's Hive app storage (field `themeMode`;
/// device-local, never synced).
///
/// Installs from before the tri-state mode saved a `bool?` in the retired
/// field `legacyHasDarkMode` (true = dark, false = light, null = not chosen).
/// It is read until the user picks a mode, and cleared by the first [write].
///
/// The app offers light and dark only: anything else, including a saved
/// `system` from an earlier version, is light.
@LazySingleton(as: ThemeModeStore)
class ThemeModeStoreImpl implements ThemeModeStore {
  /// Read at call time: the storage box opens during boot, before the theme
  /// is first read.
  PrjAppStorage get _storage => PrjAppStorage.instance;

  @override
  ThemeMode read() {
    final hasDark = switch (_storage.themeMode) {
      'dark' => true,
      'light' => false,
      _ => _storage.legacyHasDarkMode ?? false,
    };
    return hasDark ? ThemeMode.dark : ThemeMode.light;
  }

  @override
  Future<void> write(ThemeMode mode) async {
    _storage
      ..themeMode = mode.name
      ..legacyHasDarkMode = null;
    await _storage.save();
  }
}
