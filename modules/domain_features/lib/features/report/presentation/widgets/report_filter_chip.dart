import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/presentation/widgets/category/category_pop_icons.dart';

/// One selectable chip of the report filter sheet (a type or a wallet): an
/// icon (or an asset image) and a label, tinted by [color] when selected.
class ReportFilterChip extends StatelessWidget {
  const ReportFilterChip({
    super.key,
    required this.label,
    required this.hasSelected,
    required this.onTap,
    this.icon,
    this.iconAsset,
    this.color,
  });

  final String label;
  final bool hasSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? iconAsset;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final accentColor = color ?? scheme.primary;

    return CcBouncing(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_MD),
          vertical: context.respPadding(CcPaddingParams.SPACE_SM),
        ),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: hasSelected ? 0.12 : 0.04),
          borderRadius: context.brMd,
          border: Border.all(
            color: hasSelected
                ? accentColor.withValues(alpha: 0.2)
                : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconAsset != null)
              Image.asset(
                iconAsset!,
                width: context.respIconSize(baseSize: 16),
                height: context.respIconSize(baseSize: 16),
              )
            else
              PrjStyleIcon(
                popIcon: CategoryPopIcons.ofCode(icon?.codePoint),
                popSize: context.respDim(20),
                child: CcIconToken(
                  icon ?? Icons.help_outline,
                  color: accentColor,
                  size: 16,
                ),
              ),
            const CcSpaceSM(),
            CcText(
              label,
              textStyle: context.ccTextTheme.labelSmall?.copyWith(
                color: hasSelected ? accentColor : scheme.onSurface,
                fontWeight: hasSelected
                    ? CcTypographyParams.bold
                    : CcTypographyParams.medium,
                fontSize: context.respFontSize(10.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
