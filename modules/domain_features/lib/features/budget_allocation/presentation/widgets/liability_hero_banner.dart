import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../get_x/budget_allocation_controller.dart';
import 'borrow_hero_card.dart';
import 'lend_hero_card.dart';

/// Hero banner for liabilities that uses the Front/Back Card stack mechanism.
/// prioritized by frequency: Borrow (Front) and Lend (Back).
class LiabilityHeroBanner extends StatelessWidget {
  const LiabilityHeroBanner({
    required this.walletController,
    required this.borrowBalance,
    required this.lendBalance,
    required this.totalBalance,
    this.onTap,
    super.key,
  });

  final WalletController walletController;
  final RxInt borrowBalance;
  final RxInt lendBalance;
  final RxInt totalBalance;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BudgetAllocationController>();

    return Obx(() {
      final hasLendFront = controller.hasLendSectionFront.value;

      final borrowCard = BorrowHeroCard(
        walletController: walletController,
        balance: borrowBalance.value,
        hasFront: !hasLendFront,
        onTap: () => controller.navigateToLiabilityList(context),
      );

      final lendCard = LendHeroCard(
        walletController: walletController,
        balance: lendBalance.value,
        hasFront: hasLendFront,
        onTap: () => controller.navigateToLendList(context),
      );

      final frontCard = hasLendFront ? lendCard : borrowCard;
      final horizontal = context.respPadding(CcPaddingParams.SPACE_LG);

      return Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          // Invisible copy of the front card: gives the stack the card's real
          // height (and room above it for the back card), so nothing hangs out
          // of it and the section below can tie to its bottom edge.
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontal,
              context.respDim(backCardRise),
              horizontal,
              0,
            ),
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: frontCard,
            ),
          ),
          // Back Card
          _buildAnimatedCard(
            context: context,
            hasFront: false,
            child: hasLendFront ? borrowCard : lendCard,
          ),
          // Front Card
          _buildAnimatedCard(
            context: context,
            hasFront: true,
            child: frontCard,
          ),
        ],
      );
    });
  }

  /// How far the back card shows above the front one.
  static const double backCardRise = 15;

  Widget _buildAnimatedCard({
    required BuildContext context,
    required bool hasFront,
    required Widget child,
  }) {
    // Premium animation values matching TransactionTabBar pattern
    final double scale = hasFront ? 1.0 : 0.94;
    final double opacity = hasFront ? 1.0 : 0.9;
    // The front card sits `backCardRise` down, the back one at the top.
    final double yOffset = hasFront ? context.respDim(backCardRise) : 0;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 400),
      curve: const Cubic(0.2, 0.8, 0.2, 1.0),
      top: yOffset,
      left: context.respPadding(CcPaddingParams.SPACE_LG),
      right: context.respPadding(CcPaddingParams.SPACE_LG),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 400),
        curve: const Cubic(0.2, 0.8, 0.2, 1.0),
        scale: scale,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 400),
          curve: const Cubic(0.2, 0.8, 0.2, 1.0),
          opacity: opacity,
          child: child,
        ),
      ),
    );
  }
}
