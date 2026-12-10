import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/presentation/helper/wallet_icon_helper.dart';
import '../get_x/add_liquid_sheet_controller.dart';
import '../helper/wallet_pop_icons.dart';

/// Horizontal chips to pick the wallet type (bank, e-wallet, Emergency Fund).
class AddLiquidTypeSelector extends StatelessWidget {
  const AddLiquidTypeSelector({super.key, required this.controller});

  final AddLiquidSheetController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Explicitly read newType here so the parent GetX/Obx builder tracks it as a
      // dependency. Without this, the read inside the lazy ListView.builder's
      // itemBuilder would be missed during the initial build phase.
      controller.newType.value;

      final hasEmergencyFundVisible = controller.hasEmergencyFundOffered;

      final options = [
        (WalletType.bank, el.tr(PrjLocaleKeys.wallet_bank)),
        (WalletType.ewallet, el.tr(PrjLocaleKeys.wallet_ewallet)),
        if (hasEmergencyFundVisible)
          (
            WalletType.emergencyFund,
            el.tr(PrjLocaleKeys.wallet_emergency_fund),
          ),
      ];
      return CcHorizontalFadeScrollView(
        height: context.respDim(44),
        builder: (scrollController) => ListView.builder(
          scrollDirection: Axis.horizontal,
          controller: scrollController,
          padding: EdgeInsets.symmetric(vertical: context.respDim(4)),
          itemCount: options.length,
          itemBuilder: (context, index) {
            final (type, label) = options[index];
            final hasSelected = controller.newType.value == type;
            return Padding(
              padding: EdgeInsets.only(right: context.respDim(8)),
              child: CcBouncing(
                onTap: () => controller.selectType(type),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: EdgeInsets.symmetric(
                    horizontal: context.respDim(14),
                    vertical: context.respDim(10),
                  ),
                  decoration: BoxDecoration(
                    color: hasSelected
                        ? context.ccColorScheme.primary
                        : context.ccColorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrjStyleIcon(
                        popIcon: WalletPopIcons.of(type),
                        popSize: context.respIconSize(baseSize: 19),
                        child: CcPackIcon(
                          walletIconFor(type),
                          size: context.respIconSize(baseSize: 16),
                          color: hasSelected
                              ? context.ccColorScheme.onPrimary
                              : context.ccColorScheme.onSurfaceVariant,
                        ),
                      ),
                      const CcSpaceSM(),
                      CcText(
                        label,
                        textStyle: context.ccTextTheme.labelMedium?.copyWith(
                          color: hasSelected
                              ? context.ccColorScheme.onPrimary
                              : context.ccColorScheme.onSurfaceVariant,
                          fontWeight: hasSelected
                              ? CcTypographyParams.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }
}
