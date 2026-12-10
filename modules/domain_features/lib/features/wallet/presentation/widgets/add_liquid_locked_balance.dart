import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../get_x/add_liquid_sheet_controller.dart';

/// Read-only initial balance shown for a locked wallet (Emergency Fund).
class AddLiquidLockedBalance extends StatelessWidget {
  const AddLiquidLockedBalance({super.key, required this.controller});

  final AddLiquidSheetController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CcText(
            el.tr(PrjLocaleKeys.wallet_initial_balance),
            textStyle: context.ccTextTheme.labelMedium?.copyWith(
              color: context.ccColorScheme.onSurfaceVariant,
              fontWeight: CcTypographyParams.bold,
            ),
          ),
          const CcSpaceXS(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            height: 54,
            decoration: BoxDecoration(
              color: context.ccColorScheme.surfaceContainerHighest,
              borderRadius: context.brMd,
              border: Border.all(
                color: context.ccColorScheme.outlineVariant.withOpacity(0.2),
              ),
            ),
            alignment: Alignment.center,
            child: CcText(
              MoneyFormatter.formatWithSymbol(
                int.tryParse(controller.amountStr.value) ?? 0,
              ),
              align: Alignment.center,
              textAlign: TextAlign.center,
              textStyle: context.ccTextTheme.headlineMedium?.copyWith(
                fontWeight: CcTypographyParams.bold,
                color: context.ccColorScheme.primary,
              ),
            ),
          ),
          const CcSpaceXS(),
          CcText(
            el.tr(PrjLocaleKeys.wallet_balance_locked_hint),
            textStyle: context.ccTextTheme.bodySmall?.copyWith(
              color: context.ccColorScheme.onSurfaceVariant.withAlpha(50),
            ),
          ),
        ],
      ),
    );
  }
}
