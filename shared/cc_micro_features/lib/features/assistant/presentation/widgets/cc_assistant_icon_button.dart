import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

class CcAssistantIconButton extends StatelessWidget {
  const CcAssistantIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.foreground,
    this.background,
    this.hasShadow = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? foreground;
  final Color? background;
  final bool hasShadow;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: hasShadow
          ? [
              for (final shadow in context.softShadow)
                shadow.copyWith(
                  color: shadow.color.withValues(alpha: shadow.color.a * 0.30),
                ),
            ]
          : null,
    ),
    child: CcIconButton.bouncing(
      tooltip: label,
      useDebounce: false,
      width: kMinInteractiveDimension,
      height: kMinInteractiveDimension,
      backgroundColor: background,
      hasEnable: onPressed != null,
      onTap: () => onPressed?.call(),
      icon: CcPackIcon(
        icon,
        size: context.respIconSize(baseSize: 21),
        color: foreground ?? context.ccColorScheme.primary,
      ),
    ),
  );
}
