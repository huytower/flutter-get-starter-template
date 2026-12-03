import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

/// The name of the liability being edited, shown as text: it cannot be
/// changed, because the debt transactions find the liability by it.
class LiabilityNameReadout extends StatelessWidget {
  const LiabilityNameReadout({
    super.key,
    required this.label,
    required this.name,
  });

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcText(
          label,
          textStyle: context.ccTextTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
          ),
        ),
        const CcSpaceXS(),
        CcText(
          name,
          textStyle: context.ccTextTheme.titleMedium?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
