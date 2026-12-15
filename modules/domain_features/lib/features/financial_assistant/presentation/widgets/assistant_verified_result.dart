import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/domain/entities/transaction_entity.dart';

/// An entry the Assistant has read back and verified against the submitted task.
class AssistantVerifiedResult extends StatelessWidget {
  const AssistantVerifiedResult({
    super.key,
    required this.transaction,
    required this.walletName,
    required this.onView,
  });

  final TransactionEntity transaction;
  final String walletName;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final today = DateUtils.isSameDay(transaction.date, DateTime.now());
    final amount = MoneyFormatter.formatWithSymbol(
      transaction.amount,
      currencyCode: transaction.currencyCode,
    );
    final sign = transaction.type == TransactionType.expense ? '−' : '+';
    final note = transaction.note?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CcPackIcon(
              Icons.check_circle_rounded,
              color: scheme.primary,
              size: context.respIconSize(baseSize: 28),
            ),
            const CcSpaceSM(),
            Expanded(
              child: Text(
                el.tr(PrjLocaleKeys.assistant_verified_title),
                style: context.ccTextTheme.titleMedium,
              ),
            ),
          ],
        ),
        const CcSpaceSM(),
        Text(
          '$sign$amount',
          style: context.ccTextTheme.headlineMedium?.copyWith(
            color: scheme.primary,
          ),
        ),
        const CcSpaceSM(),
        _detail(
          context,
          Icons.category,
          PrjLocaleKeys.transaction_category,
          transaction.category,
        ),
        _detail(
          context,
          Icons.account_balance_wallet_outlined,
          PrjLocaleKeys.assistant_wallet_label,
          walletName,
        ),
        _detail(
          context,
          Icons.calendar_today_outlined,
          PrjLocaleKeys.assistant_date_label,
          today
              ? el.tr(PrjLocaleKeys.transaction_today)
              : el.DateFormat.yMd().format(transaction.date),
        ),
        if (note != null && note.isNotEmpty)
          _detail(
            context,
            Icons.notes_rounded,
            PrjLocaleKeys.transaction_note,
            note,
          ),
      ],
    );
  }

  Widget _detail(
    BuildContext context,
    IconData icon,
    String key,
    String value,
  ) {
    final scheme = context.ccColorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.10),
              borderRadius: context.brSm,
            ),
            child: Padding(
              padding: EdgeInsets.all(
                context.respPadding(CcPaddingParams.SPACE_XS),
              ),
              child: CcPackIcon(
                icon,
                size: context.respIconSize(baseSize: 17),
                color: scheme.primary,
              ),
            ),
          ),
          const CcSpaceSM(),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${el.tr(key)}: ',
                children: [
                  TextSpan(text: value, style: context.ccTextTheme.titleSmall),
                ],
              ),
              style: context.ccTextTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
