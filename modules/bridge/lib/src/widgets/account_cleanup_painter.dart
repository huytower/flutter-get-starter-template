import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A small glass bin and folded paper, drawn with the current sheet palette.
class AccountCleanupPainter extends CustomPainter {
  AccountCleanupPainter({
    required this.progress,
    required this.completedSteps,
    required this.hasFlyingPaper,
    required this.light,
    required this.ink,
  });
  final double progress;
  final int completedSteps;
  final bool hasFlyingPaper;
  final Color light;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    if (hasFlyingPaper) {
      if (progress >= 1) return;
      final t = Curves.easeInOutCubic.transform(progress);
      final start = Offset(
        size.width * .3,
        size.height * (.15 + (completedSteps - 1) * .3),
      );
      final end = Offset(size.width * .9, size.height * .72);
      final control = Offset(size.width * .7, -size.height * .25);
      final position =
          start * ((1 - t) * (1 - t)) +
          control * (2 * (1 - t) * t) +
          end * (t * t);
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(t * math.pi * 2);
      final radius = 10 * (1 - t * .5);
      _paper(canvas, Offset.zero, radius, 1 - t * t);
      canvas.restore();
      return;
    }

    for (var index = 0; index < completedSteps; index++) {
      _paper(
        canvas,
        Offset(
          size.width * (.32 + index * .18),
          size.height * (.82 - (index % 2) * .06),
        ),
        size.width * .1,
        .9,
      );
    }
  }

  void _paper(Canvas canvas, Offset center, double radius, double opacity) {
    final points = List.generate(7, (index) {
      final angle = index * math.pi * 2 / 7;
      final length = radius * (index.isEven ? 1 : .77);
      return center + Offset(math.cos(angle), math.sin(angle)) * length;
    });
    final path = Path()..addPolygon(points, true);
    canvas.drawPath(
      path,
      Paint()..color = Color.lerp(light, ink, .12)!.withValues(alpha: opacity),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = ink.withValues(alpha: opacity * .25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    for (final point in [points[0], points[2], points[4]]) {
      canvas.drawLine(
        center,
        point,
        Paint()
          ..color = ink.withValues(alpha: opacity * .18)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(AccountCleanupPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      completedSteps != oldDelegate.completedSteps ||
      light != oldDelegate.light ||
      ink != oldDelegate.ink ||
      hasFlyingPaper != oldDelegate.hasFlyingPaper;
}
