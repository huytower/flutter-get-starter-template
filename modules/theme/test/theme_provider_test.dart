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

class _FakeStyleStore implements AppStyleStore {
  AppStyle saved = AppStyle.standard;

  @override
  AppStyle read() => saved;

  @override
  Future<void> write(AppStyle style) async => saved = style;
}

void main() {
  test('starts from the saved mode', () {
    final provider = ThemeProvider(
      _FakeStore(ThemeMode.dark),
      _FakeStyleStore(),
    );
    expect(provider.themeMode, ThemeMode.dark);
  });

  test('setThemeMode applies, notifies and saves', () async {
    final store = _FakeStore(ThemeMode.dark);
    final provider = ThemeProvider(store, _FakeStyleStore());
    var notified = 0;
    provider.addListener(() => notified++);

    await provider.setThemeMode(ThemeMode.system);

    expect(provider.themeMode, ThemeMode.system);
    expect(notified, 1);
    expect(store.saved, ThemeMode.system);
  });

  test('setting the current mode again does nothing', () async {
    final store = _FakeStore(ThemeMode.light);
    final provider = ThemeProvider(store, _FakeStyleStore());
    var notified = 0;
    provider.addListener(() => notified++);

    await provider.setThemeMode(ThemeMode.light);

    expect(notified, 0);
    expect(store.writes, 0);
  });

  test('setStyle applies, notifies and saves', () async {
    final styleStore = _FakeStyleStore();
    final provider = ThemeProvider(_FakeStore(ThemeMode.light), styleStore);
    var notified = 0;
    provider.addListener(() => notified++);

    await provider.setStyle(AppStyle.pop);

    expect(provider.style, AppStyle.pop);
    expect(notified, 1);
    expect(styleStore.saved, AppStyle.pop);
  });

  test('only Pop themes use the bundled font', () {
    String? fontOf(ThemeData theme) =>
        theme.extension<PrjTextStyle>()!.labelSmall.fontFamily;

    expect(fontOf(createLightTheme()), isNull);
    expect(fontOf(createDarkTheme(AppStyle.standard)), isNull);
    expect(
      fontOf(createLightTheme(AppStyle.pop)),
      'packages/theme/PlusJakartaSans',
    );
    expect(
      createDarkTheme(AppStyle.pop).textTheme.bodyMedium!.fontFamily,
      'packages/theme/PlusJakartaSans',
    );
  });
}
