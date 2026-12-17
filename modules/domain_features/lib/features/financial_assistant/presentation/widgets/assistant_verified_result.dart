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
    required this.onView,
  });

  final TransactionEntity transaction;
  final String walletName;
  final String? assetName;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final secondary = scheme.onSurfaceVariant.withValues(alpha: 0.75);
    final amountColor = context.assistantOperationColor(transaction.type);
    final today = DateUtils.isSameDay(transaction.date, DateTime.now());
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
          Row(
            children: [
              Expanded(
                flex: 3,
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
              Flexible(
                flex: 2,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: onView,
                    style: TextButton.styleFrom(
                      foregroundColor: secondary,
                      padding: EdgeInsets.symmetric(
                        horizontal: context.respPadding(
                          CcPaddingParams.SPACE_XS,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            el.tr(PrjLocaleKeys.assistant_view),
                            maxLines: 2,
                            textAlign: TextAlign.end,
                            style: context.ccTextTheme.labelMedium?.copyWith(
                              color: secondary,
                            ),
                          ),
                        ),
                        const CcSpaceSM(),
                        CcPackIcon(
                          Icons.chevron_right_rounded,
                          size: context.respIconSize(baseSize: 18),
                          color: secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const CcSpaceXS(),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: context.respPadding(CcPaddingParams.SPACE_MD),
              runSpacing: context.respPadding(CcPaddingParams.SPACE_XS),
              children: [
                _metadata(
                  context,
                  Icons.category_outlined,
                  assetName ?? transaction.category,
                ),
                _metadata(
                  context,
                  Icons.account_balance_wallet_outlined,
                  '${el.tr(PrjLocaleKeys.assistant_wallet_label)} $walletName',
                ),
              ],
            ),
          ),
          if (!today) ...[
            const CcSpaceXS(),
            _metadata(
              context,
              Icons.calendar_today_outlined,
              '${el.tr(PrjLocaleKeys.assistant_date_label)}: ${el.DateFormat.yMd().format(transaction.date)}',
              hasEmphasis: true,
            ),
          ],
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
