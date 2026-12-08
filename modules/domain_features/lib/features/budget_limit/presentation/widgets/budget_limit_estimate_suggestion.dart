import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';

/// Offers an estimated limit: tap to take it, or close it.
class BudgetLimitEstimateSuggestion extends StatelessWidget {
  const BudgetLimitEstimateSuggestion({
    super.key,
    required this.amount,
    required this.onApply,
    required this.onDismiss,
  });

  final int amount;
  final VoidCallback onApply;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: context.respDim(8)),
      child: CcBouncing(
        onTap: onApply,
        borderRadius: context.brMd,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.respDim(10),
            vertical: context.respDim(8),
          ),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.08),
            borderRadius: context.brMd,
          ),
          child: Row(
            children: [
              CcPackIcon(
                Icons.auto_awesome,
                size: context.respIconSize(baseSize: 16),
                color: scheme.primary,
              ),
              const CcSpaceXS(),
              Expanded(
                child: CcText(
                  el.tr(
                    PrjLocaleKeys.budget_estimate_hint,
                    namedArgs: {
                      'amount': MoneyFormatter.formatWithSymbol(amount),
                    },
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textStyle: context.ccTextTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              CcBouncing(
                onTap: onDismiss,
                borderRadius: context.brSm,
                child: CcPackIcon(
                  Icons.close,
                  size: context.respIconSize(baseSize: 16),
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
