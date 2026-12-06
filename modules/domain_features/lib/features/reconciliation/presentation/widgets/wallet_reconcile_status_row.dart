import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'wallet_reconcile_status_chip.dart';

/// Line under a wallet's counted amount: the status chip, plus — when the
/// wallet is off — "create adjustment" / done and a review button.
class WalletReconcileStatusRow extends StatelessWidget {
  final bool hasCounted;
  final bool hasBalanced;
  final bool hasAcknowledged;
  final int diff;
  final String currencyCode;
  final VoidCallback onAcknowledge;
  final VoidCallback onReview;

  const WalletReconcileStatusRow({
    super.key,
    required this.hasCounted,
    required this.hasBalanced,
    required this.hasAcknowledged,
    required this.diff,
    required this.currencyCode,
    required this.onAcknowledge,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final chip = WalletReconcileStatusChip(
      hasCounted: hasCounted,
      hasBalanced: hasBalanced,
      hasAcknowledged: hasAcknowledged,
      diff: diff,
      currencyCode: currencyCode,
    );
    if (!hasCounted || hasBalanced) {
      return Align(alignment: Alignment.centerLeft, child: chip);
    }

    final scheme = context.ccColorScheme;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!hasAcknowledged)
          CcBouncing(
            onTap: onAcknowledge,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CcText(
                  el.tr(PrjLocaleKeys.reconciliation_create_adjustment),
                  textStyle: context.ccTextTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: CcTypographyParams.bold,
                  ),
                ),
                const CcSpaceXS(),
                Icon(
                  Icons.north_east_rounded,
                  size: context.respIconSize(baseSize: 14),
                  color: scheme.primary,
                ),
              ],
            ),
          ),
        CcIconButton.bouncing(
          icon: Icon(
            Icons.fact_check_outlined,
            size: context.respIconSize(baseSize: 18),
            color: scheme.onSurfaceVariant,
          ),
          height: context.respDim(28),
          width: context.respDim(28),
          tooltip: el.tr(PrjLocaleKeys.reconciliation_review_transactions),
          onTap: onReview,
        ),
      ],
    );

    // Wraps under the chip on a narrow tile instead of overflowing.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: context.respPadding(CcPaddingParams.SPACE_SM),
      children: [chip, actions],
    );
  }
}
