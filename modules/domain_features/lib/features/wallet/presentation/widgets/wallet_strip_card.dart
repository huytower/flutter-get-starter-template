import 'package:auto_route/auto_route.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../../../core/navigation/domain_router.gr.dart';
import '../../../../core/presentation/helper/transaction_form_helpers.dart';
import '../get_x/wallet_controller.dart';
import '../helper/wallet_pop_icons.dart';
import 'prj_wallet_item.dart';
import 'wallet_display_name.dart';

/// Unified horizontal strip of wallet cards for both Dashboard and Forms.
/// Supports selection, long-press actions, navigation, and "Add New" button.
class WalletStripCard extends StatelessWidget {
  final List<WalletEntity> wallets;
  final String? selectedWalletId;

  /// The selection accent; null takes the scheme's primary.
  final Color? activeColor;
  final LinearGradient? defaultBackgroundColor;
  final ValueChanged<String>? onWalletSelected;
  final VoidCallback? onAddNew;
  final String? addNewLabel;
  final String? emptyMessageKey;

  const WalletStripCard({
    super.key,
    required this.wallets,
    this.selectedWalletId,
    this.activeColor,
    this.defaultBackgroundColor,
    this.onWalletSelected,
    this.onAddNew,
    this.addNewLabel,
    this.emptyMessageKey,
  });

  Color _activeColorOf(BuildContext context) =>
      activeColor ?? context.ccColorScheme.primary;

  @override
  Widget build(BuildContext context) {
    // Standard singleton pattern for this project's shared controllers.
    final controller = Get.isRegistered<WalletController>()
        ? Get.find<WalletController>()
        : (getIt.isRegistered<WalletController>()
              ? Get.put(getIt<WalletController>())
              : null);

    if (wallets is RxList<WalletEntity>) {
      return Obx(() {
        (wallets as RxList<WalletEntity>).length;
        return _buildStrip(context, controller);
      });
    }
    return _buildStrip(context, controller);
  }

  Widget _buildStrip(BuildContext context, WalletController? controller) {
    if (wallets.isEmpty && onAddNew == null) {
      return _buildEmptyState(context);
    }

    final itemCount = wallets.length + (onAddNew != null ? 1 : 0);
    final labelStyle = context.ccTextTheme.labelSmall;
    final badgeHeight =
        MediaQuery.textScalerOf(
              context,
            ).scale(labelStyle?.fontSize ?? context.respFontSize(12)) *
            (labelStyle?.height ?? 1.4) +
        context.respPadding(CcPaddingParams.SPACE_SM);
    final height =
        wallets.any(
          (wallet) =>
              wallet.type == WalletType.bank &&
              wallet.cardType != WalletCardType.none,
        )
        ? (context.respDim(45) +
                  context.respPadding(CcPaddingParams.SPACE_SM) +
                  badgeHeight)
              .clamp(context.respDim(60), double.infinity)
        : context.respDim(60);

    return CcHorizontalFadeScrollView(
      height: height,
      builder: (scrollController) => ListView.separated(
        scrollDirection: Axis.horizontal,
        controller: scrollController,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const CcSpaceSM(),
        itemBuilder: (context, index) {
          if (onAddNew != null && index == wallets.length) {
            return _buildAddNewItem(context);
          }

          final wallet = wallets[index];
          return _buildReactiveWalletItem(context, wallet, controller);
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return CcSectionEmptyState(
      message: el.tr(emptyMessageKey ?? PrjLocaleKeys.wallet_empty),
      verticalPadding: 12,
      horizontalPadding: CcPaddingParams.SPACE_LG,
    );
  }

  Widget _buildReactiveWalletItem(
    BuildContext context,
    WalletEntity wallet,
    WalletController? controller,
  ) {
    final hasSelected = wallet.id == selectedWalletId;

    if (controller == null) {
      return PrjWalletItem(
        name: wallet.displayName(context),
        iconCode: wallet.iconCode,
        popIcon: WalletPopIcons.of(wallet.type),
        cardBadge:
            wallet.type == WalletType.bank &&
                wallet.cardType != WalletCardType.none
            ? el.tr(
                wallet.cardType == WalletCardType.debit
                    ? PrjLocaleKeys.wallet_card_debit
                    : PrjLocaleKeys.wallet_card_credit,
              )
            : null,
        hasSelected: hasSelected,
        activeColor: _activeColorOf(context),
        defaultBackgroundColor: defaultBackgroundColor,
        onTap: () => _handleWalletTap(context, wallet.id),
        balanceText: TransactionFormHelpers.formatShortWithSymbol(
          wallet.balance,
          currencyCode: wallet.currencyCode,
        ),
      );
    }

    return Obx(() {
      // Observe totalBalance and displayBookBalanceOf to trigger rebuild when balances change
      controller.totalBalance.value;
      controller.displayBookBalanceOf(wallet.id);

      final balance = controller.hasBalanceVisible.value
          ? controller.displayBookBalanceOf(wallet.id)
          : null;

      return PrjWalletItem(
        name: wallet.displayName(context),
        iconCode: wallet.iconCode,
        popIcon: WalletPopIcons.of(wallet.type),
        cardBadge:
            wallet.type == WalletType.bank &&
                wallet.cardType != WalletCardType.none
            ? el.tr(
                wallet.cardType == WalletCardType.debit
                    ? PrjLocaleKeys.wallet_card_debit
                    : PrjLocaleKeys.wallet_card_credit,
              )
            : null,
        hasSelected: hasSelected,
        activeColor: _activeColorOf(context),
        defaultBackgroundColor: defaultBackgroundColor,
        onTap: () => _handleWalletTap(context, wallet.id),
        balanceText: balance != null
            ? TransactionFormHelpers.formatShortWithSymbol(
                balance,
                currencyCode: controller.currencyCode.value,
              )
            : el.tr(PrjLocaleKeys.wallet_balance_hidden),
      );
    });
  }

  void _handleWalletTap(BuildContext context, String walletId) {
    if (onWalletSelected != null) {
      onWalletSelected!(walletId);
    } else {
      context.router.push(const LiquidWalletListRoute());
    }
  }

  Widget _buildAddNewItem(BuildContext context) {
    final scheme = context.ccColorScheme;

    return CcBouncing(
      onTap: onAddNew,
      borderRadius: context.brLg,
      child: Container(
        width: context.respDim(115),
        padding: EdgeInsets.all(context.respDim(12)),
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: 0.1),
          borderRadius: context.brLg,
          border: Border.all(
            color: _activeColorOf(context).withValues(alpha: 0.6),
            width: context.respDim(1),
          ),
        ),
        child: Row(
          children: [
            CcPackIcon(
              Icons.add_rounded,
              size: context.respIconSize(baseSize: 20),
              color: _activeColorOf(context),
            ),
            const CcSpaceSM(),
            Expanded(
              child: CcText(
                addNewLabel ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textStyle: context.ccTextTheme.labelMedium?.copyWith(
                  color: _activeColorOf(context),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
