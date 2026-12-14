import 'package:flutter/material.dart';

import '../../core/preference/app_style.dart';

/// Tells widgets which [AppStyle] the current theme was built for. Read it
/// with `context.appStyle`.
class PrjStyleTheme extends ThemeExtension<PrjStyleTheme> {
  const PrjStyleTheme(this.style);

  final AppStyle style;

  @override
  PrjStyleTheme copyWith({AppStyle? style}) =>
      PrjStyleTheme(style ?? this.style);

  @override
  PrjStyleTheme lerp(ThemeExtension<PrjStyleTheme>? other, double t) =>
      other is PrjStyleTheme && t >= 0.5 ? other : this;
}

extension PrjStyleContext on BuildContext {
  /// The style of the nearest theme; [AppStyle.standard] without one.
  AppStyle get appStyle =>
      Theme.of(this).extension<PrjStyleTheme>()?.style ?? AppStyle.standard;

  bool get hasPopStyle => appStyle == AppStyle.pop;

  /// Assistant artwork from the app's bundled icon set, in the active style.
  AssetImage get assistantArtwork => switch (appStyle) {
    AppStyle.standard => const AssetImage(
      'assets/icon/ic_chat_assistant_standard.webp',
    ),
    AppStyle.pop => const AssetImage('assets/icon/ic_chat_assistant_pop.webp'),
  };

  /// [weight] under Pop, null under Standard (so the widget keeps its own).
  /// Pop's font looks stiff in regular, so resting labels go heavier.
  FontWeight? popWeight(FontWeight weight) => hasPopStyle ? weight : null;
}
