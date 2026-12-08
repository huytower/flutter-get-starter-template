import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../../../../core/presentation/widgets/category/category_pop_icons.dart';
import '../../../liability/domain/entities/liability_balance_entity.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';

/// Compact horizontal card for a liability (loan) shown on the dashboard.
class LiabilityWalletPreviewCard extends StatelessWidget {
  const LiabilityWalletPreviewCard({
    super.key,
    required this.balance,
    required this.onTap,
  });

  final LiabilityBalanceEntity balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;
    final liability = balance.liability;
    final directionColor = liability.hasLend
        ? context.lendAccent
        : context.borrowAccent;

    return CcBouncing(
      onTap: onTap,
      borderRadius: context.brLg,
      child: Container(
        width: context.respDim(160),
        padding: EdgeInsets.symmetric(
          horizontal: context.respDim(12),
          vertical: context.respDim(8),
        ),
        decoration: BoxDecoration(
          gradient: context.liabilityCardGradient,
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
                  decoration: BoxDecoration(
                    color: context.hasPopStyle
                        ? context.ccColorScheme.surface
                        : null,
                    gradient: context.hasPopStyle
                        ? null
                        : context.liabilityGradient,
                    borderRadius: context.brLg,
                  ),
                  child: Center(
                    child: PrjStyleIcon(
                      popIcon: CategoryPopIcons.ofCode(
                        liability.categoryIconCode,
                      ),
                      popSize: context.respDim(24),
                      child: CcIconToken(
                        iconDataFromCode(
                          liability.categoryIconCode ?? 0,
                          fontFamily: liability.categoryIconFamily,
                        ),
                        size: 16,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ),
                const CcSpaceSM(),
                Expanded(
                  child: CcText(
                    BudgetNameHelper.getDisplayName(
                      name: liability.categoryLabel,
                      categoryNameKey: liability.categoryNameKey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textStyle: context.ccTextTheme.labelMedium?.copyWith(
                      fontWeight: CcTypographyParams.bold,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            CcDividerLine(color: scheme.onSurface.withOpacity(0.06)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildCompactStat(
                  context,
                  color: directionColor,
                  // Repaid / received, same icon as the list card's first row.
                  iconAsset: liability.hasBorrow
                      ? 'assets/icon/ic_lend.webp'
                      : 'assets/icon/ic_borrow.webp',
                  value: balance.effectiveRepaidAmount,
                ),
                _buildCompactStat(
                  context,
                  color: directionColor,
                  iconAsset: liability.hasBorrow
                      ? 'assets/icon/ic_borrow.webp'
                      : 'assets/icon/ic_lend.webp',
                  value: liability.principalAmount,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactStat(
    BuildContext context, {
    required String iconAsset,
    required Color color,
    required int value,
  }) {
    final controller = Get.find<WalletController>();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          iconAsset,
          width: context.respIconSize(baseSize: 24),
          height: context.respIconSize(baseSize: 24),
        ),
        const CcSpaceXS(),
        Obx(
          () => CcText(
            controller.hasBalanceVisible.value
                ? _formatStatValue(value, balance.liability.currencyCode)
                : '*****',
            textStyle: context.ccTextTheme.labelSmall?.copyWith(
              color: color.withOpacity(0.8),
              fontWeight: CcTypographyParams.semiBold,
            ),
          ),
        ),
      ],
    );
  }

  /// Short amount without a fraction: 261.83K reads as 261K, so the compact
  /// card keeps to whole numbers.
  String _formatStatValue(int value, String currencyCode) {
    final text = TransactionFormHelpers.formatShortWithSymbol(
      value,
      currencyCode: currencyCode,
    );
    return text.replaceFirst(RegExp(r'[.,]\d+(?=\D*$)'), '');
  }
}
