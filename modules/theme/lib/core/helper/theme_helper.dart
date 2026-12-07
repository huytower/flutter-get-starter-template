import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../../presentation/style/prj_colors.dart';
import '../../presentation/style/prj_semantic_color_scheme.dart';
import '../../presentation/style/prj_text_style.dart';

/// Creates a `ColorScheme` based on the provided `brightness`.
///
/// This helper centralizes how semantic `PrjColors` are mapped into the
/// `ColorScheme` consumed by `ThemeData`. Widgets should read colors from
/// `Theme.of(context).colorScheme` to remain decoupled from the color source.
ColorScheme createColorScheme(Brightness brightness) {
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

/// Every design-system extension of the theme for [brightness]: typography,
/// sheet highlight, page gradient, and the themable shape, surface, motion
/// and status tokens of `cc_sdk_ui`.
///
/// A visual style is a different set of these values; today the app has one
/// style, so shape, surface, motion and status use the SDK's `standard`.
List<ThemeExtension<dynamic>> createThemeExtensions(Brightness brightness) {
  final scheme = createColorScheme(brightness);
  return <ThemeExtension<dynamic>>[
    brightness == Brightness.dark ? PrjTextStyle.dark() : PrjTextStyle.light(),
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

/// Creates a light theme configuration
ThemeData createLightTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: createColorScheme(Brightness.light),
    extensions: createThemeExtensions(Brightness.light),
  );
}

/// Creates a dark theme configuration
ThemeData createDarkTheme() {
  return ThemeData.dark().copyWith(
    useMaterial3: true,
    colorScheme: createColorScheme(Brightness.dark),
    extensions: createThemeExtensions(Brightness.dark),
  );
}
