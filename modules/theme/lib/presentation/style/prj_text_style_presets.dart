import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'prj_colors.dart';
import 'prj_text_style.dart';

/// The light and dark values of [PrjTextStyle].
class PrjTextStylePresets {
  const PrjTextStylePresets._();

  static PrjTextStyle light() {
    return const PrjTextStyle(
      // Display Styles
      displayLarge: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.displayLarge,
        height: 1.12,
        color: PrjColors.highEmphasis,
      ),
      displayMedium: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.displayMedium,
        height: 1.16,
        color: PrjColors.highEmphasis,
      ),
      displaySmall: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.displaySmall,
        height: 1.22,
        color: PrjColors.highEmphasis,
      ),

      // Headline Styles
      headlineLarge: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.headlineLarge,
        height: 1.25,
        color: PrjColors.highEmphasis,
      ),
      headlineMedium: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.headlineMedium,
        height: 1.29,
        color: PrjColors.highEmphasis,
      ),
      headlineSmall: TextStyle(
        fontWeight: CcTypographyParams.semiBold,
        fontSize: CcTypographyParams.headlineSmall,
        height: 1.33,
        color: PrjColors.highEmphasis,
      ),

      // Title Styles
      titleLarge: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.titleLarge,
        height: 1.27,
        color: PrjColors.highEmphasis,
      ),
      titleMedium: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.titleMedium,
        letterSpacing: 0.1,
        height: 1.5,
        color: PrjColors.highEmphasis,
      ),
      titleSmall: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.titleSmall,
        letterSpacing: 0.1,
        height: 1.43,
        color: PrjColors.highEmphasis,
      ),

      // Body Styles
      bodyLarge: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.bodyLarge,
        letterSpacing: 0.5,
        height: 1.5,
        color: PrjColors.highEmphasis,
      ),
      bodyMedium: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.bodyMedium,
        letterSpacing: 0.25,
        height: 1.43,
        color: PrjColors.mediumEmphasis,
      ),
      bodySmall: TextStyle(
        fontWeight: CcTypographyParams.regular,
        fontSize: CcTypographyParams.bodySmall,
        letterSpacing: 0.4,
        height: 1.33,
        color: PrjColors.hint,
      ),

      // Label Styles
      labelLarge: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.labelLarge,
        letterSpacing: 0.1,
        height: 1.43,
        color: PrjColors.highEmphasis,
      ),
      labelMedium: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.labelMedium,
        height: 1.33,
        color: PrjColors.mediumEmphasis,
      ),
      labelSmall: TextStyle(
        fontWeight: CcTypographyParams.medium,
        fontSize: CcTypographyParams.labelSmall,
        height: 1.45,
        color: PrjColors.hint,
      ),
    );
  }

  static PrjTextStyle dark() {
    final base = PrjTextStylePresets.light();
    return PrjTextStyle(
      // Update colors for dark theme
      displayLarge: base.displayLarge.copyWith(color: PrjColors.onSurface),
      displayMedium: base.displayMedium.copyWith(color: PrjColors.onSurface),
      displaySmall: base.displaySmall.copyWith(color: PrjColors.onSurface),

      headlineLarge: base.headlineLarge.copyWith(color: PrjColors.onSurface),
      headlineMedium: base.headlineMedium.copyWith(color: PrjColors.onSurface),
      headlineSmall: base.headlineSmall.copyWith(color: PrjColors.onSurface),

      titleLarge: base.titleLarge.copyWith(color: PrjColors.onSurface),
      titleMedium: base.titleMedium.copyWith(color: PrjColors.onSurface),
      titleSmall: base.titleMedium.copyWith(color: PrjColors.mediumEmphasis),

      bodyLarge: base.bodyLarge.copyWith(color: PrjColors.onSurface),
      bodyMedium: base.bodyMedium.copyWith(color: PrjColors.mediumEmphasis),
      bodySmall: base.bodySmall.copyWith(color: PrjColors.hint),

      labelLarge: base.labelLarge.copyWith(color: PrjColors.onSurface),
      labelMedium: base.labelMedium.copyWith(color: PrjColors.mediumEmphasis),
      labelSmall: base.labelSmall.copyWith(color: PrjColors.hint),
    );
  }
}
