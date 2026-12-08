import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../../presentation/style/prj_colors.dart';
import '../../presentation/style/prj_semantic_color_scheme.dart';
import '../../presentation/style/prj_style_theme.dart';
import '../../presentation/style/prj_text_style.dart';
import '../preference/app_style.dart';

/// Creates a `ColorScheme` based on the provided `brightness`.
///
/// This helper centralizes how semantic `PrjColors` are mapped into the
/// `ColorScheme` consumed by `ThemeData`. Widgets should read colors from
/// `Theme.of(context).colorScheme` to remain decoupled from the color source.
ColorScheme createColorScheme(
  Brightness brightness, [
  AppStyle style = AppStyle.standard,
]) {
  final bool hasDark = brightness == Brightness.dark;
  final baseScheme = hasDark
      ? const ColorScheme.dark()
      : const ColorScheme.light();

  return baseScheme.copyWith(
    primary: PrjColors.primary,
    primaryContainer: hasDark
        ? PrjColors.darkPrimaryContainer
        : PrjColors.primaryContainer,
    onPrimary: PrjColors.onPrimary,
    onPrimaryContainer: PrjColors.onPrimaryContainer,
    secondary: PrjColors.secondary,
    secondaryContainer: PrjColors.secondaryContainer,
    onSecondary: PrjColors.onSecondary,
    onSecondaryContainer: PrjColors.onSecondaryContainer,
    surface: hasDark ? PrjColors.darkSurface : PrjColors.surface,
    surfaceVariant: hasDark
        ? PrjColors.darkSurfaceVariant
        : PrjColors.surfaceVariant,
    background: hasDark ? PrjColors.darkBackground : PrjColors.background,
    error: PrjColors.error,
    onSurface: hasDark ? PrjColors.darkOnSurface : PrjColors.onSurface,
    onSurfaceVariant: hasDark
        ? PrjColors.darkOnSurfaceVariant
        : style == AppStyle.pop
        ? PrjColors.popOnSurfaceVariant
        : PrjColors.onSurfaceVariant,
    onBackground: hasDark ? PrjColors.darkOnBackground : PrjColors.onBackground,
    onError: PrjColors.onError,
    brightness: brightness,
  );
}

/// The highlight every bottom sheet takes (see `CcSheetCard`).
CcSheetTheme createSheetTheme(ColorScheme scheme) =>
    CcSheetTheme(accent: scheme.spotlight, highlightText: scheme.spotlightText);

/// The branded page gradient (`CcGradientBackground`) for [brightness].
CcGradientColors createGradientColors(Brightness brightness) =>
    brightness == Brightness.dark
    ? CcGradientColors.dark(
        top: PrjColors.darkGradientTop,
        bottom: PrjColors.darkGradientBottom,
      )
    : CcGradientColors.light(
        top: PrjColors.gradientTop,
        bottom: PrjColors.gradientBottom,
      );

/// The Pop style's font, bundled by this package.
const String popFontFamily = 'PlusJakartaSans';

/// Every design-system extension of the theme for [brightness] and [style]:
/// typography, sheet highlight, page gradient, and the themable shape,
/// surface, motion and status tokens of `cc_sdk_ui`.
///
/// Pop differs only in its font and icons, so the tokens are the same.
List<ThemeExtension<dynamic>> createThemeExtensions(
  Brightness brightness, [
  AppStyle style = AppStyle.standard,
]) {
  final scheme = createColorScheme(brightness, style);
  final textStyle = brightness == Brightness.dark
      ? PrjTextStyle.dark()
      : PrjTextStyle.light();
  return <ThemeExtension<dynamic>>[
    style == AppStyle.pop
        ? textStyle.withFont(popFontFamily, package: 'theme')
        : textStyle,
    PrjStyleTheme(style),
    createSheetTheme(scheme),
    createGradientColors(brightness),
    CcShapeTheme.standard,
    CcSurfaceTheme.standard,
    CcMotionTheme.standard,
    const CcStatusColors(
      success: PrjColors.success,
      warning: PrjColors.warning,
      error: PrjColors.error,
      info: PrjColors.info,
    ),
  ];
}

/// Sets the Pop font on every Material text style of [theme], so text that
/// does not use the design-system styles changes too.
ThemeData _withStyleFont(ThemeData theme, AppStyle style) {
  if (style != AppStyle.pop) return theme;
  TextTheme font(TextTheme text) =>
      text.apply(fontFamily: popFontFamily, package: 'theme');
  return theme.copyWith(
    textTheme: font(theme.textTheme),
    primaryTextTheme: font(theme.primaryTextTheme),
  );
}

/// Creates a light theme configuration
ThemeData createLightTheme([AppStyle style = AppStyle.standard]) {
  return _withStyleFont(
    ThemeData(
      useMaterial3: true,
      colorScheme: createColorScheme(Brightness.light, style),
      extensions: createThemeExtensions(Brightness.light, style),
    ),
    style,
  );
}

/// Creates a dark theme configuration
ThemeData createDarkTheme([AppStyle style = AppStyle.standard]) {
  return _withStyleFont(
    ThemeData.dark().copyWith(
      useMaterial3: true,
      colorScheme: createColorScheme(Brightness.dark, style),
      extensions: createThemeExtensions(Brightness.dark, style),
    ),
    style,
  );
}
