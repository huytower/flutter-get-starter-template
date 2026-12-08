import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/presentation/widgets/asset_stat_item.dart';
import '../../../../core/presentation/widgets/category/category_pop_icons.dart';
import '../get_x/wallet_controller.dart';
import 'wallet_display_name.dart';

class InvestmentWalletListItem extends StatelessWidget {
  final WalletEntity wallet;
  final int contributed;
  final int returned;
  final bool hasEditMode;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Widget? dragHandle;

  const InvestmentWalletListItem({
    super.key,
    required this.wallet,
    required this.contributed,
    required this.returned,
    this.hasEditMode = false,
    this.canDelete = true,
    required this.onEdit,
    required this.onDelete,
    this.dragHandle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(
        bottom: context.respDim(CcPaddingParams.SPACE_MD),
      ),
      child: _buildMainCard(context),
    );
  }

  CcEditableListItem _buildMainCard(BuildContext context) {
    return CcEditableListItem(
      hasEditMode: hasEditMode,
      hasDeletable: canDelete,
      onEdit: onEdit,
      onDelete: onDelete,
      dragHandle: dragHandle,
      header: _buildHeader(context),
      stats: [
        AssetStatItem(
          label: el.tr(PrjLocaleKeys.report_investment_returned),
          value: returned,
          color: context.ccStatusColors.success,
          icon: const CcPackIcon(Icons.auto_graph_rounded),
          currencyCode: Get.isRegistered<WalletController>()
              ? Get.find<WalletController>().currencyCode.value
              : wallet.currencyCode,
        ),
        const CcSpaceXS(),
        Divider(
          color: context.ccColorScheme.onSurface.withValues(alpha: 0.06),
          height: 1,
        ),
        const CcSpaceXS(),
        AssetStatItem(
          label: el.tr(PrjLocaleKeys.report_investment_contributed),
          value: contributed,
          color: context.ccColorScheme.onSurfaceVariant,
          icon: const CcPackIcon(Icons.eco),
          currencyCode: Get.isRegistered<WalletController>()
              ? Get.find<WalletController>().currencyCode.value
              : wallet.currencyCode,
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Row(
      children: [
        Container(
          width: context.respDim(30),
          height: context.respDim(30),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.hasPopStyle ? context.ccColorScheme.surface : null,
            gradient: context.hasPopStyle
                ? null
                : context.investmentGoldGradient,
            borderRadius: context.brMd,
          ),
          child: PrjStyleIcon(
            popIcon: CategoryPopIcons.ofCode(wallet.iconCode),
            popSize: context.respDim(26),
            child: CcIconToken(
              iconDataFromCode(wallet.iconCode),
              size: 14,
              color: context.onInvestmentGold,
            ),
          ),
        ),
        const CcSpaceXS(),
        Expanded(
          child: CcText(
            wallet.displayName(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textStyle: context.ccTextTheme.labelLarge?.copyWith(
              fontWeight: CcTypographyParams.bold,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
