import 'dart:io';

import 'package:app_config/data/datasources/local/box/app_storage/prj_app_storage.dart';
import 'package:app_config/data/datasources/local/box/hive_encryption_migration.dart';
import 'package:app_config/data/datasources/local/box/hive_key_store.dart';
import 'package:app_config/data/datasources/local/box/prj_hive_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mobile_flutter_template/data/datasources/theme_mode_store_impl.dart';

void main() {
  late Directory directory;
  final store = ThemeModeStoreImpl();

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('theme_mode_store_');
    Hive.init(directory.path);
    PrjAppStorage.registerAdapterOnly();
    await HiveEncryptionMigration.ensureMigrated(
      directory: directory,
      keyStore: InMemoryHiveKeyStore(),
    );
    await PrjAppStorage.register();
  });

  tearDownAll(() async {
    await Hive.close();
    if (directory.existsSync()) await directory.delete(recursive: true);
  });

  /// A fresh storage record holding [legacyHasDarkMode] / [themeMode].
  Future<void> givenStorage({
    bool? legacyHasDarkMode,
    String? themeMode,
  }) async {
    final box = Hive.box<PrjAppStorage>(PrjHiveBox.APP_BOX_NAME);
    final storage = PrjAppStorage(
      legacyHasDarkMode: legacyHasDarkMode,
      themeMode: themeMode,
    );
    await box.put(PrjHiveBox.keyDefault, storage);
    PrjAppStorage.instance = storage;
  }

  test('a new install is light', () async {
    await givenStorage();
    expect(store.read(), ThemeMode.light);
  });

  test('a saved "system" from an earlier version is light', () async {
    await givenStorage(themeMode: 'system');
    expect(store.read(), ThemeMode.light);
  });

  group('an install from before the tri-state mode', () {
    test('keeps dark', () async {
      await givenStorage(legacyHasDarkMode: true);
      expect(store.read(), ThemeMode.dark);
    });

    test('keeps light', () async {
      await givenStorage(legacyHasDarkMode: false);
      expect(store.read(), ThemeMode.light);
    });
  });

  test('the saved mode wins over the retired flag', () async {
    await givenStorage(legacyHasDarkMode: true, themeMode: 'light');
    expect(store.read(), ThemeMode.light);
  });

  test('an unknown saved value falls back to light', () async {
    await givenStorage(themeMode: 'sepia');
    expect(store.read(), ThemeMode.light);
  });

  test('write saves the mode, clears the retired flag, persists', () async {
    await givenStorage(legacyHasDarkMode: true);

    await store.write(ThemeMode.light);

    final saved = Hive.box<PrjAppStorage>(
      PrjHiveBox.APP_BOX_NAME,
    ).get(PrjHiveBox.keyDefault)!;
    expect(saved.themeMode, 'light');
    expect(saved.legacyHasDarkMode, isNull);
    expect(store.read(), ThemeMode.light, reason: 'the old flag is gone');
  });
}
