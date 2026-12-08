import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../../core/presentation/widgets/category/category_pop_icons.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';

/// Compact horizontal card for an investment asset shown on the dashboard.
class InvestmentWalletPreviewCard extends StatelessWidget {
  const InvestmentWalletPreviewCard({
    required this.wallet,
    required this.onTap,
    super.key,
  });

  final WalletEntity wallet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final controller = Get.find<WalletController>();

    return CcBouncing(
      onTap: onTap,
      borderRadius: context.brLg,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CcGlassyGradientBackground(
              centerColor: context.investmentAccent.withValues(alpha: 0.04),
              endColor: context.investmentAccent.withValues(alpha: 0.08),
            ),
          ),
          Container(
            width: context.respDim(160),
            padding: EdgeInsets.symmetric(
              horizontal: context.respDim(12),
              vertical: context.respDim(8),
            ),
            decoration: BoxDecoration(
              gradient: context.investmentGoldCardGradient,
              borderRadius: context.brLg,
              border: context.borderSubtle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: context.respDim(28),
                      height: context.respDim(28),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.hasPopStyle
                            ? context.ccColorScheme.surface
                            : null,
                        gradient: context.hasPopStyle
                            ? null
                            : context.investmentGoldGradient,
                        borderRadius: context.brLg,
                      ),
                      child: PrjStyleIcon(
                        popIcon: CategoryPopIcons.ofCode(wallet.iconCode),
                        popSize: context.respDim(24),
                        child: CcIconToken(
                          iconDataFromCode(wallet.iconCode),
                          size: 16,
                          color: context.onInvestmentGold,
                        ),
                      ),
                    ),
                    const CcSpaceSM(),
                    Expanded(
                      child: Builder(
                        builder: (builderContext) {
                          final displayName = BudgetNameHelper.getDisplayName(
                            name: wallet.name,
                            categoryNameKey: wallet.categoryNameKey,
                          );
                          return CcText(
                            displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textStyle: builderContext.ccTextTheme.labelMedium
                                ?.copyWith(
                                  fontWeight: CcTypographyParams.bold,
                                  color: scheme.onSurface,
                                ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                CcDividerLine(color: scheme.onSurface.withValues(alpha: 0.06)),
                Obx(() {
                  final stats = controller.investmentStatsOf(wallet.id);
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCompactStat(
                        context,
                        icon: Icons.auto_graph_rounded,
                        color: context.ccStatusColors.success,
                        value: stats.returned,
                      ),
                      _buildCompactStat(
                        context,
                        icon: Icons.eco_outlined,
                        color: scheme.onSurfaceVariant,
                        value: stats.contributed,
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStat(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required int value,
  }) {
    final controller = Get.find<WalletController>();

    return Obx(
      () => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CcPackIcon(
            icon,
            size: context.respIconSize(baseSize: 12),
            color: color.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 4),
          CcText(
            controller.hasBalanceVisible.value
                ? _formatStatValue(value, controller.currencyCode.value)
                : '*****',
            textStyle: context.ccTextTheme.labelSmall?.copyWith(
              color: color.withValues(alpha: 0.8),
              fontWeight: CcTypographyParams.semiBold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatStatValue(int value, String currencyCode) {
    return TransactionFormHelpers.formatShortWithSymbol(
      value,
      currencyCode: currencyCode,
    );
  }
}
