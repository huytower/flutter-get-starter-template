import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

class CcAssistantIconButton extends StatelessWidget {
  const CcAssistantIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: CcPackIcon(
      icon,
      size: context.respIconSize(baseSize: 21),
      color: onPressed == null
          ? context.ccColorScheme.outline
          : context.ccColorScheme.primary,
    ),
  );
}
