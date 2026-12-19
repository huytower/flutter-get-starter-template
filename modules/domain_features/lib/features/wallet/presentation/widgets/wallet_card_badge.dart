import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:theme/export_theme.dart';

class WalletCardBadge extends StatelessWidget {
  const WalletCardBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final accent = context.expenseAccent;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withValues(alpha: 0.12),
          context.ccColorScheme.surface,
        ),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
        borderRadius: context.brPill,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: context.ccTextTheme.labelSmall?.copyWith(color: accent),
        ),
      ),
    );
  }
}
