import 'dart:math' as math;

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'account_cleanup_painter.dart';

/// Decorative motion never holds up completion of the underlying operation.
class AccountCleanupArt extends StatelessWidget {
  const AccountCleanupArt({
    super.key,
    required this.completedSteps,
    this.hasFlyingPaper = false,
  });
  final int completedSteps;
  final bool hasFlyingPaper;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final hasReducedMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: hasReducedMotion || completedSteps == 0
            ? Duration.zero
            : const Duration(milliseconds: 600),
        child: hasFlyingPaper
            ? null
            : Image.asset(
                'assets/icon/account_cleanup_bin.png',
                package: 'theme',
                cacheWidth: 180,
                fit: BoxFit.contain,
              ),
        builder: (_, progress, artwork) {
          final shake = hasFlyingPaper || hasReducedMotion
              ? 0.0
              : math.sin(progress * math.pi * 6) * (1 - progress) * 1.5;
          return Transform.translate(
            offset: Offset(shake, 0),
            child: CustomPaint(
              foregroundPainter: AccountCleanupPainter(
                progress: progress,
                completedSteps: completedSteps,
                hasFlyingPaper: hasFlyingPaper,
                light: scheme.surface,
                ink: scheme.onSurfaceVariant,
              ),
              child: artwork == null
                  ? const SizedBox.expand()
                  : SizedBox.expand(child: artwork),
            ),
          );
        },
      ),
    );
  }
}
