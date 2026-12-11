import 'dart:io';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';
import 'package:theme/presentation/icon/prj_pop_controls.dart';

void main() {
  test('every glyph in the pack has its icon file', () {
    final names = {
      ...PrjPopIconPack.glyphs.values,
      ...PrjPopIconPack.arrows.values,
    };
    expect(names, isNotEmpty);
    for (final name in names) {
      expect(
        File(PrjPopIcons.assetOf(name)).existsSync(),
        isTrue,
        reason: name,
      );
    }
  });

  test('every navigation tab has its icon file', () {
    for (final name in [
      PrjPopIcons.navAllocation,
      PrjPopIcons.navTransaction,
      PrjPopIcons.navProfile,
    ]) {
      expect(
        File(PrjPopIcons.assetOf(name)).existsSync(),
        isTrue,
        reason: name,
      );
    }
  });

  test('only the Pop theme registers the icon pack', () {
    for (final brightness in Brightness.values) {
      expect(
        createThemeExtensions(brightness).whereType<CcIconPack>(),
        isEmpty,
      );
      expect(
        createThemeExtensions(brightness, AppStyle.pop).whereType<CcIconPack>(),
        hasLength(1),
      );
    }
  });

  Future<void> pump(WidgetTester tester, AppStyle style, Widget icon) =>
      tester.pumpWidget(
        MaterialApp(
          theme: createLightTheme(style),
          themeAnimationDuration: Duration.zero,
          home: Scaffold(body: Center(child: icon)),
        ),
      );

  testWidgets('a pack icon keeps the glyph size in both styles', (
    tester,
  ) async {
    const icon = CcPackIcon(Icons.language_rounded, size: 22);
    await pump(tester, AppStyle.standard, icon);
    expect(find.byType(SvgPicture), findsNothing);
    final glyphSize = tester.getSize(find.byType(CcPackIcon));

    await pump(tester, AppStyle.pop, icon);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.getSize(find.byType(CcPackIcon)), glyphSize);
  });

  testWidgets('Pop draws controls and white glyphs too, not brand marks', (
    tester,
  ) async {
    await pump(
      tester,
      AppStyle.pop,
      const Column(
        children: [
          CcPackIcon(Icons.language_rounded, color: Colors.white),
          CcPackIcon(Icons.chevron_right),
          CcPackIcon(Icons.close, color: Colors.white),
          CcPackIcon(Icons.facebook),
        ],
      ),
    );
    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(find.byType(Icon), findsOneWidget);
  });

  test('a glyph is either colour art or a control ball, not both', () {
    final art = {...PrjPopIconPack.glyphs.keys, ...PrjPopIconPack.arrows.keys};
    expect(PrjPopControls.shapes.keys.where(art.contains), isEmpty);
  });

  testWidgets('every control ball parses, in every kind of colour', (
    tester,
  ) async {
    const tints = [
      Color(0xFF1B1B1F), // text, light theme
      Color(0xFFE4E1E6), // text, dark theme
      Color(0xFF4F7CFF), // accent
      Color(0xFFB8C4FF), // accent, dark theme
      Colors.white, // on a coloured fill
    ];
    await tester.runAsync(() async {
      for (final entry in PrjPopControls.shapes.entries) {
        for (final tint in tints) {
          final svg = entry.value.svg(tint);
          final picture = await vg.loadPicture(SvgStringLoader(svg), null);
          expect(picture.size, const Size(28, 28), reason: '${entry.key}');
          picture.picture.dispose();
        }
      }
    });
  });
}
