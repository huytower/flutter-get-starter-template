import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// The host artwork is the focus on an empty chat and a watermark behind messages.
class CcAssistantArtwork extends StatelessWidget {
  const CcAssistantArtwork({
    super.key,
    required this.image,
    required this.extent,
    this.hasWatermark = false,
  });

  final ImageProvider<Object> image;
  final double extent;
  final bool hasWatermark;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final haloAlpha = hasWatermark ? 0.04 : 0.18;
    return IgnorePointer(
      child: SizedBox.square(
        dimension: extent * 1.36,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                scheme.primary.withValues(alpha: haloAlpha),
                scheme.secondary.withValues(alpha: haloAlpha * 0.6),
                Colors.transparent,
              ],
              stops: const [0, 0.58, 1],
            ),
          ),
          child: Center(
            child: Image(
              image: image,
              width: extent,
              height: extent,
              fit: BoxFit.contain,
              opacity: hasWatermark ? const AlwaysStoppedAnimation(0.1) : null,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }
}
