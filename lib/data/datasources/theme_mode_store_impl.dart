import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:theme/export_theme.dart';

/// Keeps the theme mode in the device's Hive app storage (field `themeMode`;
/// device-local, never synced).
///
/// Installs from before the tri-state mode saved a `bool?` in the retired
/// field `legacyHasDarkMode` (true = dark, false = light, null = system). It
/// is read until the user picks a mode, and cleared by the first [write].
@LazySingleton(as: ThemeModeStore)
class ThemeModeStoreImpl implements ThemeModeStore {
  /// Read at call time: the storage box opens during boot, before the theme
  /// is first read.
  PrjAppStorage get _storage => PrjAppStorage.instance;

  @override
  ThemeMode read() {
    final saved = ThemeMode.values.asNameMap()[_storage.themeMode];
    if (saved != null) return saved;
    return switch (_storage.legacyHasDarkMode) {
      true => ThemeMode.dark,
      false => ThemeMode.light,
      null => ThemeMode.system,
    };
  }

  @override
  Future<void> write(ThemeMode mode) async {
    _storage
      ..themeMode = mode.name
      ..legacyHasDarkMode = null;
    await _storage.save();
  }
}
