import 'package:flutter/material.dart';

import 'style/prj_colors.dart';

/// Paints the app backdrop behind the navigator, including system insets.
class PrjPageBackground extends StatelessWidget {
  const PrjPageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return child;

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-0.25, -1),
              end: Alignment(0.25, 1),
              colors: [
                PrjColors.darkPageTop,
                PrjColors.darkPageUpper,
                PrjColors.darkPageLower,
                PrjColors.darkPageBottom,
              ],
              stops: [0, 0.35, 0.72, 1],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.15),
              radius: 0.95,
              colors: [
                PrjColors.darkPageGlow.withValues(alpha: 0.16),
                PrjColors.darkPageGlow.withValues(alpha: 0),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
