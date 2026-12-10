import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Repaints the two gradient stops of the arrow icons in shades of [accent],
/// keeping their white and highlight parts.
class PrjAccentColorMapper extends ColorMapper {
  const PrjAccentColorMapper(this.accent);

  final Color accent;

  /// The gradient stops written in `arrow_up.svg` / `arrow_down.svg`.
  static const Color _lightStop = Color(0xFF6EC1FF);
  static const Color _darkStop = Color(0xFF1565C0);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (color == _lightStop) {
      return Color.lerp(accent, const Color(0xFFFFFFFF), 0.4)!;
    }
    if (color == _darkStop) return accent.withValues(alpha: 1);
    return color;
  }

  // The picture cache is keyed by the mapper.
  @override
  bool operator ==(Object other) =>
      other is PrjAccentColorMapper && other.accent == accent;

  @override
  int get hashCode => accent.hashCode;
}
