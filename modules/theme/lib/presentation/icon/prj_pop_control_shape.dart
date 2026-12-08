import 'package:flutter/painting.dart';

/// What a [PrjPopControlShape] draws on its ball.
enum PrjPopControlKind {
  /// Rounded strokes, shrunk onto the ball.
  stroke,

  /// Filled shapes, shrunk onto the ball.
  fill,

  /// An empty selection control (radio, check box): a pale socket.
  socket,
}

/// A Pop control icon (back, close, chevrons, ...) as a glossy 3D ball, like
/// the pack's arrow art, in the colour the glyph would have had:
/// - a gradient ball with white marks;
/// - slate for grey and black text colours, which would give a dull ball;
/// - dark marks on a light ball when the colour is light (dark theme);
/// - a frosted bubble when the colour is white (it sits on a coloured fill).
///
/// Drawn on a 24-unit grid inside a slightly larger view box, so that the
/// pack's 1.2 artwork scale brings it back to the glyph's size.
///
/// ```dart
/// SvgPicture.string(PrjPopControls.shapes[Icons.close]!.svg(color))
/// ```
class PrjPopControlShape {
  /// [paths] are drawn [scale] times their size, [width] wide once scaled.
  const PrjPopControlShape.stroke(
    this.paths, {
    this.width = 3,
    this.scale = 0.56,
    this.hasSquare = false,
  }) : kind = PrjPopControlKind.stroke;

  const PrjPopControlShape.fill(this.paths, {this.hasSquare = false})
    : kind = PrjPopControlKind.fill,
      width = 0,
      scale = 0.56;

  /// White marks already sized for the ball (a plus or a minus on it).
  const PrjPopControlShape.ball(this.paths)
    : kind = PrjPopControlKind.stroke,
      width = 2.5,
      scale = 1,
      hasSquare = false;

  /// An unchecked radio, or a check box when [hasSquare].
  const PrjPopControlShape.socket({this.hasSquare = false})
    : kind = PrjPopControlKind.socket,
      paths = const [],
      width = 0,
      scale = 1;

  final PrjPopControlKind kind;
  final List<String> paths;
  final double width;
  final double scale;

  /// A rounded square instead of a ball (check boxes).
  final bool hasSquare;

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);
  static const Color _slateTop = Color(0xFF9AA9C0);
  static const Color _slateBottom = Color(0xFF34425A);
  static const Color _slateLightTop = Color(0xFFF4F7FB);
  static const Color _slateLightBottom = Color(0xFFAEBBCD);
  static const Color _slateInk = Color(0xFF1E293B);

  /// The SVG document for [tint] (its alpha is applied by the caller).
  String svg(Color tint) {
    final color = tint.withValues(alpha: 1);
    final hasWhite = color.r == 1 && color.g == 1 && color.b == 1;
    final hasLight = !hasWhite && color.computeLuminance() > 0.45;
    final hasNeutral = HSLColor.fromColor(color).saturation < 0.18;
    final top = hasNeutral
        ? (hasLight ? _slateLightTop : _slateTop)
        : Color.lerp(color, _white, hasLight ? 0.35 : 0.42)!;
    final bottom = hasNeutral
        ? (hasLight ? _slateLightBottom : _slateBottom)
        : Color.lerp(color, _black, hasLight ? 0.12 : 0.28)!;
    final ink = hasLight
        ? _hex(hasNeutral ? _slateInk : Color.lerp(color, _black, 0.78)!)
        : '#FFFFFF';
    final body = kind == PrjPopControlKind.socket
        ? _socket(hasWhite, hasLight ? top : bottom)
        : _body(hasWhite, top, bottom);
    final glyph = switch (kind) {
      PrjPopControlKind.stroke => _strokes(ink),
      PrjPopControlKind.fill => _fills(ink),
      PrjPopControlKind.socket => '',
    };
    return '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="-2 -2 28 28">$body$glyph</svg>';
  }

  String get _outline => hasSquare
      ? '<rect x="1.75" y="1.75" width="20.5" height="20.5" rx="6.5"'
      : '<circle cx="12" cy="12" r="10.5"';

  String _gradient(Color top, Color bottom) => [
    '<defs><linearGradient id="b" x1="0" y1="0" x2="0.6" y2="1">',
    '<stop offset="0" stop-color="${_hex(top)}"/>',
    '<stop offset="1" stop-color="${_hex(bottom)}"/>',
    '</linearGradient></defs>',
  ].join();

  String _gloss(bool hasWhite) =>
      '<ellipse cx="8.8" cy="6.2" rx="4.4" ry="2.1" fill="#FFFFFF" opacity="${hasWhite ? '.4' : '.32'}"/>';

  /// The ball (or square): gradient, or frosted on a coloured fill.
  String _body(bool hasWhite, Color top, Color bottom) => [
    if (hasWhite) ...[
      '$_outline fill="#FFFFFF" opacity=".26"/>',
      '$_outline fill="none" stroke="#FFFFFF" stroke-width=".9" opacity=".55"/>',
    ] else ...[
      _gradient(top, bottom),
      '$_outline fill="url(#b)"/>',
    ],
    _gloss(hasWhite),
  ].join();

  /// An empty socket: a see-through body with a coloured rim, so it reads
  /// as empty on any background.
  String _socket(bool hasWhite, Color rim) => [
    if (hasWhite) ...[
      '$_outline fill="#FFFFFF" opacity=".16"/>',
      '$_outline fill="none" stroke="#FFFFFF" stroke-width="2.2" opacity=".9"/>',
    ] else
      '$_outline fill="${_hex(rim)}" fill-opacity=".14" stroke="${_hex(rim)}" stroke-width="2.2"/>',
    _gloss(hasWhite),
  ].join();

  String get _scaled =>
      'transform="translate(12 12) scale($scale) translate(-12 -12)"';

  String _strokes(String ink) {
    final stroke = (width / scale).toStringAsFixed(2);
    return '<g $_scaled><path d="${paths.join(' ')}" fill="none" stroke="$ink" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round"/></g>';
  }

  String _fills(String ink) =>
      '<g $_scaled><path d="${paths.join(' ')}" fill="$ink" fill-rule="evenodd"/></g>';

  static String _hex(Color c) {
    String part(double v) =>
        (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${part(c.r)}${part(c.g)}${part(c.b)}';
  }
}
