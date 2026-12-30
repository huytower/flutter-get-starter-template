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
  Widget build(BuildContext context) => IntrinsicWidth(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final type in [WalletCardType.debit, WalletCardType.credit])
          Expanded(child: _option(context, type)),
      ],
    ),
  );

  Widget _option(BuildContext context, WalletCardType type) {
    final hasSelected = value == type;
    final accent = context.expenseAccent;
    final label = el.tr(
      type == WalletCardType.debit
          ? PrjLocaleKeys.wallet_card_debit
          : PrjLocaleKeys.wallet_card_credit,
    );
    void toggle() => onChanged(hasSelected ? WalletCardType.none : type);
    return Semantics(
      checked: hasSelected,
      label: label,
      onTap: toggle,
      child: ExcludeSemantics(
        child: TextButton(
          key: ValueKey(type),
          onPressed: toggle,
          style: TextButton.styleFrom(
            foregroundColor: accent,
            overlayColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.symmetric(
              horizontal: context.respPadding(CcPaddingParams.SPACE_XS),
            ),
          ),
          child: Row(
            children: [
              IgnorePointer(
                child: SizedBox.square(
                  dimension: context.respIconSize(baseSize: 18),
                  child: CcPackCheckbox(
                    value: hasSelected,
                    onChanged: (_) => toggle(),
                    activeColor: accent,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
              const CcSpaceSM(),
              Text(
                label,
                style: context.ccTextTheme.labelSmall?.copyWith(color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
