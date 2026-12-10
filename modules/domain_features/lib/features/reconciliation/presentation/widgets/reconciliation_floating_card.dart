import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'reconciliation_confirm_button.dart';
import 'reconciliation_summary.dart';

/// The totals and the single confirm button, on a dark card so the numbers
/// stay readable over the content. In the dark theme the card is a tinted,
/// outlined surface, so it stands off the page.
///
/// By default it floats at the bottom of the page. On a landscape tablet the
/// page docks it in the right column instead ([isDocked]): no safe area, no
/// outer margin, no width cap. A short window (a phone held sideways, a flip
/// cover) puts the button beside the totals so the card takes one row of
/// height instead of two.
class ReconciliationFloatingCard extends StatelessWidget {
  const ReconciliationFloatingCard({super.key, this.isDocked = false});

  final bool isDocked;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final hasDark = scheme.brightness == Brightness.dark;
    final margin = context.respPadding(CcPaddingParams.SPACE_MD);
    final hasShortWindow =
        !isDocked &&
        !context.windowHeightClass.hasAtLeast(CcWindowHeightClass.medium);

    final summary = ReconciliationSummary(
      labelColor: scheme.onPrimary,
      // primaryContainer is a dark teal in the dark theme.
      balancedColor: hasDark
          ? Color.lerp(scheme.primary, scheme.onPrimary, 0.5)
          : scheme.primaryContainer,
      // errorContainer is a dark red here; a light red reads on the dark fill.
      mismatchColor: Color.lerp(scheme.error, scheme.onPrimary, 0.6),
    );
    const button = ReconciliationConfirmButton();

    final card = Container(
      padding: EdgeInsets.all(context.respPadding(CcPaddingParams.SPACE_LG)),
      decoration: BoxDecoration(
        color: hasDark
            ? Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.16),
                scheme.surface,
              )
            : Color.lerp(scheme.primary, scheme.onSurface, 0.8),
        borderRadius: context.brLg,
        border: hasDark
            ? Border.all(color: scheme.primary.withValues(alpha: 0.6))
            : null,
        boxShadow: context.themedShadow(
          const CcShadowToken(opacity: 0.25, blur: 16, offset: Offset(0, 6)),
          // onSurface is light in the dark theme and would glow.
          color: hasDark ? scheme.shadow : scheme.onSurface,
        ),
      ),
      child: hasShortWindow
          ? Row(
              children: [
                Expanded(child: summary),
                const CcSpaceLG(),
                SizedBox(width: context.respDim(180), child: button),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [summary, const CcSpaceMD(), button],
            ),
    );
    if (isDocked) return card;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, 0, margin, margin),
        child: CcMaxWidth(maxWidth: CcTwoColumn.defaultMaxWidth, child: card),
      ),
    );
  }
}
