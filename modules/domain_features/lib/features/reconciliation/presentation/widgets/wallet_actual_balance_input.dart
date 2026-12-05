import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/prj_amount_input_section.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// The counted-amount box of a wallet: the entry forms' [PrjAmountInputSection]
/// in its compact form (no quick chips), driven by the money keypad.
class WalletActualBalanceInput extends StatelessWidget {
  /// Counted amount, or null while the wallet has not been counted yet.
  final int? actual;
  final bool hasEditing;
  final String currencyCode;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const WalletActualBalanceInput({
    super.key,
    required this.actual,
    required this.hasEditing,
    required this.currencyCode,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return PrjAmountInputSection(
      label: el.tr(PrjLocaleKeys.reconciliation_actual),
      amountStr: (actual ?? 0).toString(),
      hasQuickChips: false,
      compact: true,
      isEmpty: actual == null,
      hasKeypadVisible: hasEditing,
      activeColor: context.ccColorScheme.primary,
      currencyCode: currencyCode,
      onTap: onTap,
      onClear: actual == null ? null : onClear,
    );
  }
}
