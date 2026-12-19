import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

class WalletCardTypeSelector extends StatelessWidget {
  const WalletCardTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final WalletCardType value;
  final ValueChanged<WalletCardType> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.max,
    children: [
      for (final type in WalletCardType.values)
        Expanded(child: _option(context, type)),
    ],
  );

  Widget _option(BuildContext context, WalletCardType type) {
    final hasSelected = value == type;
    final accent = context.expenseAccent;
    final label = el.tr(
      type == WalletCardType.debit
          ? PrjLocaleKeys.wallet_card_debit
          : PrjLocaleKeys.wallet_card_credit,
    );
    return Semantics(
      checked: hasSelected,
      inMutuallyExclusiveGroup: true,
      child: TextButton(
        key: ValueKey(type),
        onPressed: () => onChanged(type),
        style: TextButton.styleFrom(
          foregroundColor: accent,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.symmetric(
            horizontal: context.respPadding(CcPaddingParams.SPACE_XS),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CcPackIcon(
              hasSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: context.respIconSize(baseSize: 16),
              color: accent.withValues(alpha: hasSelected ? 1 : 0.5),
            ),
            const CcSpaceSM(),
            Text(
              label,
              style: context.ccTextTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: hasSelected
                    ? CcTypographyParams.semiBold
                    : context.ccTextTheme.labelSmall?.fontWeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
