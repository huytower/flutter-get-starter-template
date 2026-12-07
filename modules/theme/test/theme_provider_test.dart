import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

class _FakeStore implements ThemeModeStore {
  _FakeStore(this.saved);

  ThemeMode saved;
  int writes = 0;

  @override
  ThemeMode read() => saved;

  @override
  Future<void> write(ThemeMode mode) async {
    saved = mode;
    writes++;
  }
}

void main() {
  test('starts from the saved mode', () {
    final provider = ThemeProvider(_FakeStore(ThemeMode.dark));
    expect(provider.themeMode, ThemeMode.dark);
  });

  test('setThemeMode applies, notifies and saves', () async {
    final store = _FakeStore(ThemeMode.dark);
    final provider = ThemeProvider(store);
    var notified = 0;
    provider.addListener(() => notified++);

    await provider.setThemeMode(ThemeMode.system);

    expect(provider.themeMode, ThemeMode.system);
    expect(notified, 1);
    expect(store.saved, ThemeMode.system);
  });

  test('setting the current mode again does nothing', () async {
    final store = _FakeStore(ThemeMode.light);
    final provider = ThemeProvider(store);
    var notified = 0;
    provider.addListener(() => notified++);

    await provider.setThemeMode(ThemeMode.light);

    expect(notified, 0);
    expect(store.writes, 0);
  });
}
