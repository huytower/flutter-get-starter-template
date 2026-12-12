import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../style/prj_style_theme.dart';
import 'prj_accent_color_mapper.dart';
import 'prj_pop_icons.dart';

/// An icon that follows the app style: the colour icon [popIcon] under Pop,
/// otherwise [child]. Also shows [child] when [popIcon] is null (no colour
/// icon for it).
///
/// ```dart
/// PrjStyleIcon(
///   popIcon: PrjPopIcons.camera,
///   popSize: context.respDim(27),
///   child: const Icon(Icons.camera_alt_outlined),
/// )
/// ```
class PrjStyleIcon extends StatelessWidget {
  const PrjStyleIcon({
    super.key,
    required this.popIcon,
    required this.popSize,
    required this.child,
    this.accentColor,
  });

  /// Recolours a single-hue icon (the arrows) when its colour means
  /// something, such as the transaction type.
  final Color? accentColor;

  /// A name from [PrjPopIcons] or the category table.
  final String? popIcon;

  /// Width and height of the colour icon, already responsive.
  final double popSize;

  /// The Standard icon.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final name = popIcon;
    if (name == null || !context.hasPopStyle) return child;
    final appAsset = PrjPopIcons.appAssetOf(name);
    if (appAsset != null) {
      return Image.asset(
        appAsset,
        width: popSize,
        height: popSize,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => child,
      );
    }
    return SvgPicture.asset(
      PrjPopIcons.assetOf(name),
      package: 'theme',
      width: popSize,
      height: popSize,
      colorMapper: accentColor == null
          ? null
          : PrjAccentColorMapper(accentColor!),
    );
  }
}
