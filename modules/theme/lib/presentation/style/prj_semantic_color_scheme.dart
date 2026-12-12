import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'prj_colors.dart';

/// App-specific (personal-finance) semantic colors, read as
/// `context.ccColorScheme.investment` etc. Moved out of cc_sdk_ui because
/// "investment" and "liability" are this app's business concepts.
extension PrjSemanticColorScheme on ColorScheme {
  /// A card fill that lets the shared dark page backdrop show through.
  Color pageCardSurface(Color lightSurface) => brightness == Brightness.dark
      ? onSurface.withValues(alpha: 0.08)
      : lightSurface;

  Color get investment => CcBaseColors.yellow600;

  Color get investmentSecondary =>
      CcBaseColors.yellow600.withValues(alpha: 0.8);

  Color get liability => CcBaseColors.violet600;

  Color get liabilitySecondary => CcBaseColors.violet600.withValues(alpha: 0.8);

  /// The warm accent of a highlighted sheet: its colour wash and icon.
  Color get spotlight => CcBaseColors.warningAmber;

  /// Text picked out on that wash: deep orange, lighter on dark surfaces.
  Color get spotlightText => brightness == Brightness.dark
      ? CcBaseColors.orange400
      : CcBaseColors.orange700;

  /// The voucher-shaped section title: the same pale paper in light and dark.
  Color get titleTicket => PrjColors.titleTicket;

  /// Text on [titleTicket].
  Color get onTitleTicket => PrjColors.onTitleTicket;

  /// The gold of VIP badges and cards.
  Color get vipAccent => CcBaseColors.warningAmber;

  /// A neutral, "no data yet" banner tint that light text stays readable on.
  Color get mutedBanner =>
      brightness == Brightness.dark ? CcBaseColors.gray700 : outline;

  /// The end of a [mutedBanner] gradient; null keeps the default end.
  Color? get mutedBannerEnd =>
      brightness == Brightness.dark ? CcBaseColors.gray600 : null;
}
