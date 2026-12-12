import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/export_theme.dart';

void main() {
  testWidgets('the dark backdrop fills the window behind the scaffold', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: createLightTheme(),
        darkTheme: createDarkTheme(AppStyle.pop),
        themeMode: ThemeMode.dark,
        builder: (_, child) => PrjPageBackground(child: child!),
        home: const Scaffold(body: SafeArea(child: Text('Page'))),
      ),
    );

    final background = find.byType(PrjPageBackground);
    final decorations = tester
        .widgetList<DecoratedBox>(
          find.descendant(of: background, matching: find.byType(DecoratedBox)),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>();
    final linear = decorations
        .map((decoration) => decoration.gradient)
        .whereType<LinearGradient>()
        .single;
    expect(linear.colors.first, PrjColors.darkPageTop);
    expect(linear.colors.last, PrjColors.darkPageBottom);
    expect(decorations.any((box) => box.gradient is RadialGradient), isTrue);
    expect(tester.getSize(background), tester.getSize(find.byType(Scaffold)));
    expect(
      Theme.of(tester.element(find.text('Page'))).scaffoldBackgroundColor,
      Colors.transparent,
    );
  });

  testWidgets('light mode renders the child directly', (tester) async {
    const child = SizedBox.expand();
    await tester.pumpWidget(
      MaterialApp(
        theme: createLightTheme(),
        home: const PrjPageBackground(child: child),
      ),
    );

    final background = tester.element(find.byType(PrjPageBackground));
    background.visitChildElements((element) => expect(element.widget, child));
  });
}
