import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/domain/entities/transaction_entity.dart';
import '../../domain/entities/assistant_operation.dart';
import '../helper/assistant_operation_style.dart';

/// Compact verified entry. Notes and other details remain in the transaction.
class AssistantVerifiedResult extends StatelessWidget {
  const AssistantVerifiedResult({
    super.key,
    required this.transaction,
    required this.walletName,
    this.assetName,
    this.hasDuplicate = false,
    required this.onView,
  });

  final TransactionEntity transaction;
  final String walletName;
  final String? assetName;
  final bool hasDuplicate;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final hasToday = DateUtils.isSameDay(
      transaction.date.toLocal(),
      DateTime.now(),
    );
    final scheme = context.ccColorScheme;
    final secondary = scheme.onSurfaceVariant.withValues(alpha: 0.75);
    final amountColor = context.assistantOperationColor(transaction.type);
    final amount = MoneyFormatter.formatWithSymbol(
      transaction.amount,
      currencyCode: transaction.currencyCode,
    );
    final sign = AssistantOperation.isOutflow(transaction.type) ? '−' : '+';
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasDuplicate) ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
                  vertical: context.respPadding(CcPaddingParams.SPACE_XS),
                ),
                decoration: BoxDecoration(
                  color: context.ccStatusColors.error.withValues(alpha: 0.08),
                  borderRadius: context.brPill,
                  border: Border.all(
                    color: context.ccStatusColors.error.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CcPackIcon(
                      Icons.warning_amber_rounded,
                      size: context.respIconSize(baseSize: 16),
                      color: context.ccStatusColors.error,
                    ),
                    const CcSpaceSM(),
                    Flexible(
                      child: Text(
                        el.tr(PrjLocaleKeys.assistant_duplicate_badge),
                        style: context.ccTextTheme.labelSmall?.copyWith(
                          color: context.ccStatusColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const CcSpaceXS(),
          ],
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '$sign$amount',
                      style: context.ccTextTheme.headlineMedium?.copyWith(
                        color: amountColor,
                        fontWeight: CcTypographyParams.semiBold,
                      ),
                    ),
                  ),
                ),
              ),
              const CcSpaceSM(),
              CcIconButton.bouncing(
                tooltip: el.tr(PrjLocaleKeys.assistant_view),
                onTap: onView,
                useDebounce: false,
                width: kMinInteractiveDimension,
                height: kMinInteractiveDimension,
                icon: CcPackIcon(
                  Icons.chevron_right_rounded,
                  size: context.respIconSize(baseSize: 18),
                  color: secondary,
                ),
              ),
            ],
          ),
          const CcSpaceXS(),
          LayoutBuilder(
            builder: (context, constraints) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _metadata(
                      context,
                      Icons.category_outlined,
                      assetName ?? transaction.category,
                    ),
                    const CcSpaceSM(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _metadata(
                          context,
                          Icons.account_balance_wallet_outlined,
                          '${el.tr(PrjLocaleKeys.assistant_wallet_label)} $walletName',
                        ),
                        if (!hasToday) ...[
                          const CcSpaceMD(),
                          _metadata(
                            context,
                            Icons.calendar_today_outlined,
                            el.DateFormat.yMd().add_Hm().format(
                              transaction.date.toLocal(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metadata(
    BuildContext context,
    IconData icon,
    String text, {
    bool hasEmphasis = false,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CcPackIcon(
        icon,
        size: context.respIconSize(baseSize: 16),
        color: hasEmphasis
            ? context.ccColorScheme.primary
            : context.ccColorScheme.onSurfaceVariant.withValues(alpha: 0.75),
      ),
      const CcSpaceSM(),
      Flexible(
        child: Text(
          text,
          style: context.ccTextTheme.bodySmall?.copyWith(
            fontWeight: hasEmphasis ? CcTypographyParams.semiBold : null,
            color: hasEmphasis
                ? context.ccColorScheme.primary
                : context.ccColorScheme.onSurfaceVariant.withValues(
                    alpha: 0.75,
                  ),
          ),
        ),
      ),
    ],
  );
}
