import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import 'reconciliation_confirm_button.dart';
import 'reconciliation_summary.dart';

/// Floating card pinned to the bottom of the page: the totals and the single
/// confirm button. Dark fill, so the numbers stay readable over the content.
class ReconciliationFloatingCard extends StatelessWidget {
  const ReconciliationFloatingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final margin = context.respPadding(CcPaddingParams.SPACE_MD);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, 0, margin, margin),
        child: CcMaxWidth(
          maxWidth: CcTwoColumn.defaultMaxWidth,
          child: Container(
            padding: EdgeInsets.all(
              context.respPadding(CcPaddingParams.SPACE_LG),
            ),
            decoration: BoxDecoration(
              color: Color.lerp(scheme.primary, scheme.onSurface, 0.8),
              borderRadius: context.brLg,
              boxShadow: [
                BoxShadow(
                  color: scheme.onSurface.withValues(alpha: 0.25),
                  blurRadius: context.respDim(16),
                  offset: Offset(0, context.respDim(6)),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ReconciliationSummary(
                  labelColor: scheme.onPrimary,
                  balancedColor: scheme.primaryContainer,
                  mismatchColor: scheme.errorContainer,
                ),
                const CcSpaceMD(),
                const ReconciliationConfirmButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
