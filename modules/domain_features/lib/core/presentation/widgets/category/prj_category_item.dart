import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:theme/export_theme.dart';

/// A selectable category card: icon on top, [label] below.
///
/// [label] is shown as is — pass already-translated text.
class PrjCategoryItem extends StatelessWidget {
  const PrjCategoryItem({
    super.key,
    required this.iconCode,
    this.iconFamily,
    required this.label,
    required this.hasSelected,
    required this.onTap,
    this.activeColor,
    this.width,
    this.popIcon,
    this.contentShadows,
  });

  final int iconCode;
  final String? iconFamily;
  final String label;
  final bool hasSelected;
  final VoidCallback onTap;
  final Color? activeColor;
  final double? width;
  final List<BoxShadow>? contentShadows;

  /// Colour icon shown under the Pop style (see `CategoryPopIcons`).
  final String? popIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final effectiveActiveColor = activeColor ?? scheme.primary;

    return CcInteractionWrapper(
      onTap: onTap,
      hasBouncing: true,
      useDebounce: false,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (hasSelected)
            Positioned.fill(
              child: CcGlassyGradientBackground(
                centerColor: effectiveActiveColor.withValues(alpha: 0.04),
                endColor: effectiveActiveColor.withValues(alpha: 0.08),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: width ?? context.respDim(75),
            decoration: BoxDecoration(
              color: hasSelected
                  ? effectiveActiveColor.withValues(alpha: 0.02)
                  : scheme.onSurface.withValues(alpha: 0.02),
              borderRadius: context.brLg,
              border: Border.all(
                color: hasSelected
                    ? effectiveActiveColor.withValues(alpha: 0.04)
                    : scheme.onSurface.withValues(alpha: 0.02),
                width: context.respDim(1),
              ),
            ),
            child: CcPadding(
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildCategoryIcon(
                    context,
                    hasSelected,
                    effectiveActiveColor,
                  ),
                  const CcSpaceXS(),
                  CcText(
                    label,
                    textAlign: TextAlign.center,
                    align: Alignment.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textStyle: context.ccTextTheme.labelSmall?.copyWith(
                      shadows: contentShadows,
                      fontWeight: hasSelected
                          ? CcTypographyParams.bold
                          : context.popWeight(FontWeight.w600) ??
                                CcTypographyParams.regular,
                      color: hasSelected
                          ? effectiveActiveColor
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              4,
              6,
              6,
              4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryIcon(
    BuildContext context,
    bool hasSelected,
    Color activeColor,
  ) {
    final scheme = context.ccColorScheme;

    return Container(
      width: context.respDim(35),
      height: context.respDim(35),
      decoration: BoxDecoration(
        color: hasSelected
            ? activeColor.withValues(alpha: 0.04)
            : scheme.onSurface.withValues(alpha: 0.02),
        borderRadius: context.brMd,
        boxShadow: contentShadows,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (hasSelected)
            Positioned.fill(
              child: CcGlassyGradientIcon(
                centerColor: activeColor.withValues(alpha: 0.08),
                endColor: activeColor.withValues(alpha: 0.16),
              ),
            ),
          PrjStyleIcon(
            popIcon: popIcon,
            popSize: context.respDim(31),
            child: CcIcon(
              icon: iconDataFromCode(iconCode, fontFamily: iconFamily),
              size: context.respIconSize(baseSize: 18),
              color: hasSelected ? activeColor : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
