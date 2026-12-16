import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// Places a launcher above the host's navigation inset. The host chooses
/// where it is visible and what to open when tapped.
class CcAssistantLauncher extends StatelessWidget {
  const CcAssistantLauncher({
    super.key,
    required this.child,
    required this.label,
    required this.onOpen,
    this.hasVisible = true,
    this.artwork,
    this.hasNavigationOverlay = false,
  });

  final Widget child;
  final String label;
  final VoidCallback onOpen;
  final bool hasVisible;

  /// Overlays the upper trailing edge of bottom navigation supplied as [child].
  /// The strip reserves the protruding half, keeping page actions clear.
  final bool hasNavigationOverlay;

  /// Optional branded icon supplied by the host, including its own colours.
  final ImageProvider<Object>? artwork;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final padding = media.padding;
    final show = hasVisible && media.viewInsets.bottom == 0;
    final diameter = context.respDim(52).clamp(48.0, 64.0);
    final gap = context.respDim(8);
    final scheme = context.ccColorScheme;
    final image = artwork;
    return Stack(
      fit: hasNavigationOverlay ? StackFit.loose : StackFit.expand,
      children: [
        if (hasNavigationOverlay)
          Padding(
            padding: EdgeInsets.only(top: show ? diameter / 2 : 0),
            child: child,
          )
        else
          MediaQuery(
            data: media.copyWith(
              padding: padding.copyWith(
                bottom: padding.bottom + (show ? diameter + gap : 0),
              ),
            ),
            child: child,
          ),
        if (show)
          PositionedDirectional(
            end:
                context.respDim(12) +
                (Directionality.of(context) == TextDirection.ltr
                    ? padding.right
                    : padding.left),
            top: hasNavigationOverlay ? 0 : null,
            bottom: hasNavigationOverlay ? null : padding.bottom + gap,
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1,
              child: SizedBox.square(
                dimension: diameter,
                child: FloatingActionButton(
                  heroTag: null,
                  shape: const CircleBorder(),
                  tooltip: label,
                  backgroundColor: image == null
                      ? scheme.primary
                      : Colors.transparent,
                  foregroundColor: image == null
                      ? scheme.onPrimary
                      : scheme.primary,
                  elevation: image == null ? null : 0,
                  focusElevation: image == null ? null : 0,
                  hoverElevation: image == null ? null : 0,
                  highlightElevation: image == null ? null : 0,
                  onPressed: onOpen,
                  child: image == null
                      ? CcPackIcon(
                          Icons.sms_rounded,
                          color: scheme.onPrimary,
                          size: context.respIconSize(baseSize: 22),
                        )
                      : Image(
                          image: image,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
