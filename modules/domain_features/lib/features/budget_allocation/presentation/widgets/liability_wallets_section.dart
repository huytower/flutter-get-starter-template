import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/presentation/widgets/ticket/seam_ticket_section.dart';
import '../../../guideline/export_guideline.dart';
import '../../../liability/export_liability.dart';
import '../get_x/budget_allocation_controller.dart';
import 'borrow_wallets_card.dart';
import 'lend_wallets_card.dart';

/// The liability group of the Budget Allocation page: the [hero] card stack,
/// then the borrow or lend cards, titled by a ticket over the seam between
/// them ([SeamTicketSection]) that also holds add and see all.
class LiabilityWalletsSection extends StatelessWidget {
  const LiabilityWalletsSection({
    required this.hero,
    required this.borrowBalances,
    required this.lendBalances,
    required this.onAddLiability,
    required this.onSeeAll,
    required this.hasLendFront,
    this.showGuidelineBadge = false,
    this.badgeColor,
    super.key,
  });

  /// The card stack above the cards; the ticket overlaps its bottom edge.
  final Widget hero;
  final List<LiabilityBalanceEntity> borrowBalances;
  final List<LiabilityBalanceEntity> lendBalances;
  final VoidCallback onAddLiability;
  final VoidCallback onSeeAll;
  final bool hasLendFront;
  final bool showGuidelineBadge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BudgetAllocationController>();
    final hasBothEmpty = borrowBalances.isEmpty && lendBalances.isEmpty;

    final Widget activeCard = hasLendFront
        ? LendWalletsCard(
            balances: lendBalances,
            onSeeAll: () => controller.navigateToLendList(context),
          )
        : BorrowWalletsCard(
            balances: borrowBalances,
            onSeeAll: () => controller.navigateToLiabilityList(context),
          );

    return SeamTicketSection(
      hasHeroBleed: true,
      hero: hero,
      title: hasLendFront
          ? el.tr(PrjLocaleKeys.liability_lend)
          : el.tr(PrjLocaleKeys.liability_list_title),
      actions: _buildActions(context, controller),
      badge: showGuidelineBadge ? _buildBadge(context) : null,
      // The ticket covers the top of the cards: keep it off them.
      body: Padding(
        padding: EdgeInsets.only(top: context.respDim(4)),
        child: SizedBox(
          height: context.respDim(hasBothEmpty ? 45 : 95),
          width: double.infinity,
          child: activeCard,
        ),
      ),
    );
  }

  Widget _buildBadge(BuildContext context) {
    final guideline = getIt<GuidelineProvider>();
    return PrjGuidelineBadge(
      size: context.respDim(6),
      label: guideline.bannerDescription,
      labelAbove: false,
      growRight: false,
    );
  }

  /// [warning icon] [SM] [add] [see all], after the title.
  Widget _buildActions(
    BuildContext context,
    BudgetAllocationController controller,
  ) {
    final activeBalances = hasLendFront ? lendBalances : borrowBalances;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CcSpaceXS(),
        const CcIconToken(Icons.warning_amber_outlined, size: 16),
        const CcSpaceSM(),
        CcBouncing(
          onTap: onAddLiability,
          child: const CcIconToken(Icons.add_circle_outline_rounded, size: 20),
        ),
        if (activeBalances.isNotEmpty) ...[
          const CcSpaceXS(),
          CcTextButton(
            text: el.tr(PrjLocaleKeys.wallet_see_all),
            onTap: () {
              if (hasLendFront) {
                controller.navigateToLendList(context);
              } else {
                controller.navigateToLiabilityList(context);
              }
            },
          ),
        ],
      ],
    );
  }
}
