import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'wallet_reconcile_status_chip.dart';

/// Line under a wallet's counted amount: the status chip, plus — when the
/// wallet is off — a line with "create adjustment" and, at the tile's right
/// edge, the link that opens the wallet's transactions in the report.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        chip,
        Row(
          children: [
            if (!hasAcknowledged) ...[
              Expanded(child: _buildAdjustAction(context)),
              const CcSpaceSM(),
            ],
            // Takes the rest of the line, so it stays on the right edge and a
            // long label wraps instead of overflowing.
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: _buildReviewAction(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAdjustAction(BuildContext context) {
    final color = context.ccColorScheme.primary;

    return CcBouncing(
      onTap: onAcknowledge,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              el.tr(PrjLocaleKeys.reconciliation_create_adjustment),
              style: context.ccTextTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: CcTypographyParams.bold,
              ),
            ),
          ),
          const CcSpaceSM(),
          CcPackIcon(
            Icons.north_east_rounded,
            size: context.respIconSize(baseSize: 14),
            color: color,
          ),
        ],
      ),
    );
  }

  Widget _buildReviewAction(BuildContext context) {
    final color = context.ccColorScheme.onSurfaceVariant;

    return CcBouncing(
      onTap: onReview,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              el.tr(PrjLocaleKeys.reconciliation_review_transactions),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: context.ccTextTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: CcTypographyParams.medium,
              ),
            ),
          ),
          const CcSpaceSM(),
          SizedBox.square(
            dimension: context.respDim(28),
            child: Center(
              child: CcPackIcon(
                Icons.fact_check_outlined,
                size: context.respIconSize(baseSize: 18),
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
