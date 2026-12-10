import 'package:flutter/material.dart';

import 'prj_text_style_presets.dart';

/// A collection of text styles following Material Design guidelines.
///
/// This class implements ThemeExtension for better theming support and provides
/// consistent typography across the application.
///
/// ## Usage
///
/// ```dart
/// // In your theme configuration:
/// MaterialApp(
///   theme: ThemeData(
///     extensions: <ThemeExtension<dynamic>>[
///       PrjTextStyle.light(),
///     ],
///   ),
///   darkTheme: ThemeData.dark().copyWith(
///     extensions: <ThemeExtension<dynamic>>[
///       PrjTextStyle.dark(),
///     ],
///   ),
/// );
///
/// // In your widgets:
/// Text(
///   'Hello World',
///   style: Theme.of(context).extension<PrjTextStyle>()?.displayLarge,
/// )
/// ```
class PrjTextStyle extends ThemeExtension<PrjTextStyle> {
  // Typography tokens are defined in CcTypographyParams (cc_sdk_ui)

  // Display Styles (Material 3)
  final TextStyle displayLarge;
  final TextStyle displayMedium;
  final TextStyle displaySmall;

  // Headline Styles
  final TextStyle headlineLarge;
  final TextStyle headlineMedium;
  final TextStyle headlineSmall;

  // Title Styles
  final TextStyle titleLarge;
  final TextStyle titleMedium;
  final TextStyle titleSmall;

  // Body Styles
  final TextStyle bodyLarge;
  final TextStyle bodyMedium;
  final TextStyle bodySmall;

  // Label Styles
  final TextStyle labelLarge;
  final TextStyle labelMedium;
  final TextStyle labelSmall;

  /// Creates a [PrjTextStyle] with the given styles.
  const PrjTextStyle({
    required this.displayLarge,
    required this.displayMedium,
    required this.displaySmall,
    required this.headlineLarge,
    required this.headlineMedium,
    required this.headlineSmall,
    required this.titleLarge,
    required this.titleMedium,
    required this.titleSmall,
    required this.bodyLarge,
    required this.bodyMedium,
    required this.bodySmall,
    required this.labelLarge,
    required this.labelMedium,
    required this.labelSmall,
  });

  /// Creates a light theme text style configuration.
  factory PrjTextStyle.light() => PrjTextStylePresets.light();

  /// Creates a dark theme text style configuration.
  factory PrjTextStyle.dark() => PrjTextStylePresets.dark();

  /// The same styles in [fontFamily] from [package].
  PrjTextStyle withFont(String fontFamily, {String? package}) {
    TextStyle font(TextStyle style) =>
        style.apply(fontFamily: fontFamily, package: package);
    return PrjTextStyle(
      displayLarge: font(displayLarge),
      displayMedium: font(displayMedium),
      displaySmall: font(displaySmall),
      headlineLarge: font(headlineLarge),
      headlineMedium: font(headlineMedium),
      headlineSmall: font(headlineSmall),
      titleLarge: font(titleLarge),
      titleMedium: font(titleMedium),
      titleSmall: font(titleSmall),
      bodyLarge: font(bodyLarge),
      bodyMedium: font(bodyMedium),
      bodySmall: font(bodySmall),
      labelLarge: font(labelLarge),
      labelMedium: font(labelMedium),
      labelSmall: font(labelSmall),
    );
  }

  @override
  ThemeExtension<PrjTextStyle> copyWith({
    TextStyle? displayLarge,
    TextStyle? displayMedium,
    TextStyle? displaySmall,
    TextStyle? headlineLarge,
    TextStyle? headlineMedium,
    TextStyle? headlineSmall,
    TextStyle? titleLarge,
    TextStyle? titleMedium,
    TextStyle? titleSmall,
    TextStyle? bodyLarge,
    TextStyle? bodyMedium,
    TextStyle? bodySmall,
    TextStyle? labelLarge,
    TextStyle? labelMedium,
    TextStyle? labelSmall,
  }) {
    return PrjTextStyle(
      displayLarge: displayLarge ?? this.displayLarge,
      displayMedium: displayMedium ?? this.displayMedium,
      displaySmall: displaySmall ?? this.displaySmall,
      headlineLarge: headlineLarge ?? this.headlineLarge,
      headlineMedium: headlineMedium ?? this.headlineMedium,
      headlineSmall: headlineSmall ?? this.headlineSmall,
      titleLarge: titleLarge ?? this.titleLarge,
      titleMedium: titleMedium ?? this.titleMedium,
      titleSmall: titleSmall ?? this.titleSmall,
      bodyLarge: bodyLarge ?? this.bodyLarge,
      bodyMedium: bodyMedium ?? this.bodyMedium,
      bodySmall: bodySmall ?? this.bodySmall,
      labelLarge: labelLarge ?? this.labelLarge,
      labelMedium: labelMedium ?? this.labelMedium,
      labelSmall: labelSmall ?? this.labelSmall,
    );
  }

  @override
  ThemeExtension<PrjTextStyle> lerp(
    ThemeExtension<PrjTextStyle>? other,
    double t,
  ) {
    if (other is! PrjTextStyle) {
      return this;
    }
    return PrjTextStyle(
      displayLarge: TextStyle.lerp(displayLarge, other.displayLarge, t)!,
      displayMedium: TextStyle.lerp(displayMedium, other.displayMedium, t)!,
      displaySmall: TextStyle.lerp(displaySmall, other.displaySmall, t)!,
      headlineLarge: TextStyle.lerp(headlineLarge, other.headlineLarge, t)!,
      headlineMedium: TextStyle.lerp(headlineMedium, other.headlineMedium, t)!,
      headlineSmall: TextStyle.lerp(headlineSmall, other.headlineSmall, t)!,
      titleLarge: TextStyle.lerp(titleLarge, other.titleLarge, t)!,
      titleMedium: TextStyle.lerp(titleMedium, other.titleMedium, t)!,
      titleSmall: TextStyle.lerp(titleSmall, other.titleSmall, t)!,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t)!,
      bodyMedium: TextStyle.lerp(bodyMedium, other.bodyMedium, t)!,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t)!,
      labelLarge: TextStyle.lerp(labelLarge, other.labelLarge, t)!,
      labelMedium: TextStyle.lerp(labelMedium, other.labelMedium, t)!,
      labelSmall: TextStyle.lerp(labelSmall, other.labelSmall, t)!,
    );
  }

  /// Returns the text theme for Material 3.
  TextTheme get textTheme {
    return TextTheme(
      displayLarge: displayLarge,
      displayMedium: displayMedium,
      displaySmall: displaySmall,
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      headlineSmall: headlineSmall,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      titleSmall: titleSmall,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    );
  }
}
