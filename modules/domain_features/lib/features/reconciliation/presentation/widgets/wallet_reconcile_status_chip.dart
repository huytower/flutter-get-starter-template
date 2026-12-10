import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';

/// Pill showing where a wallet stands: not counted, matched, or off by an
/// amount (green once the user has agreed to an adjustment).
class WalletReconcileStatusChip extends StatelessWidget {
  final bool hasCounted;
  final bool hasBalanced;
  final bool hasAcknowledged;
  final int diff;
  final String currencyCode;

  const WalletReconcileStatusChip({
    super.key,
    required this.hasCounted,
    required this.hasBalanced,
    required this.hasAcknowledged,
    required this.diff,
    required this.currencyCode,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    final IconData icon;
    final Color color;
    final String label;
    if (!hasCounted) {
      icon = Icons.radio_button_unchecked_rounded;
      color = scheme.onSurfaceVariant;
      label = el.tr(PrjLocaleKeys.reconciliation_not_counted);
    } else if (hasBalanced) {
      icon = Icons.check_circle_rounded;
      color = scheme.primary;
      label = el.tr(PrjLocaleKeys.reconciliation_matched);
    } else {
      icon = hasAcknowledged ? Icons.check_circle_rounded : Icons.error_rounded;
      color = hasAcknowledged ? scheme.primary : scheme.error;
      label = el.tr(
        PrjLocaleKeys.reconciliation_lech,
        namedArgs: {
          'amount':
              '${diff > 0 ? '+' : '-'}${formatCurrencyWithSymbol(diff.abs(), currencyCode: currencyCode)}',
        },
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
        vertical: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(context.respDim(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CcPackIcon(
            icon,
            size: context.respIconSize(baseSize: 14),
            color: color,
          ),
          const CcSpaceSM(),
          Flexible(
            child: CcText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: CcTypographyParams.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
