import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/presentation/widgets/ticket/peeking_title_ticket.dart';
import '../../../guideline/export_guideline.dart';
import '../../../wallet/export_wallet.dart';
import 'investment_wallet_preview_card.dart';

/// The investment group of the Budget Allocation page: the [hero] banner, then
/// the investment wallets in a horizontal list.
///
/// There is no title row: the title and the actions (add, see all) sit in one
/// [PeekingTitleTicket], laid in front of the seam between the banner and the
/// list and tucked at the right edge, so the two stay close together. The
/// ticket only covers the banner's bottom padding and the cards' top padding.
class InvestmentWalletsSection extends StatelessWidget {
  InvestmentWalletsSection({
    required this.hero,
    required this.wallets,
    required this.onAddInvestment,
    required this.onSeeAll,
    this.showGuidelineBadge = false,
    this.badgeColor,
    super.key,
  });

  /// The banner above the list; the ticket overlaps its bottom edge.
  final Widget hero;
  final List<WalletEntity> wallets;
  final VoidCallback onAddInvestment;
  final VoidCallback onSeeAll;
  final bool showGuidelineBadge;
  final Color? badgeColor;

  /// Ties the ticket to the bottom of [hero], wherever the list ends up.
  final LayerLink _heroBottom = LayerLink();

  /// Height of the list, as tall as an investment preview card.
  static const double listHeight = 95;

  @override
  Widget build(BuildContext context) {
    final gap = context.respPadding(CcPaddingParams.SPACE_SM);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          // Stretched: the ticket lines up with the section's right edge.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompositedTransformTarget(link: _heroBottom, child: hero),
            SizedBox(height: gap),
            if (wallets.isEmpty)
              _buildEmptyState(context)
            else
              _buildHorizontalList(context),
          ],
        ),
        // Painted last, so it is in front of both the banner and the list;
        // centred on the gap between them, at the right edge.
        Positioned(
          top: 0,
          right: 0,
          child: CompositedTransformFollower(
            link: _heroBottom,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.centerRight,
            offset: Offset(0, gap / 2),
            child: _buildTicket(context),
          ),
        ),
      ],
    );
  }

  Widget _buildTicket(BuildContext context) {
    final ticket = PeekingTitleTicket(
      title: el.tr(PrjLocaleKeys.wallet_investments),
      trailing: _buildTicketActions(context),
    );
    if (!showGuidelineBadge) return ticket;

    final guideline = getIt<GuidelineProvider>();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ticket,
        // On the part of the ticket that shows while it is tucked away.
        Positioned(
          top: context.respPadding(CcPaddingParams.SPACE_XS),
          right: context.respDim(48),
          child: PrjGuidelineBadge(
            size: context.respDim(6),
            label: guideline.bannerDescription,
            labelAbove: false,
            growRight: false,
            onTap: () => guideline.hasDescriptionHidden = true,
            onLabelTap: () => guideline.hasDescriptionHidden = true,
          ),
        ),
      ],
    );
  }

  /// [trend icon] [SM] [add] [see all], after the title.
  Widget _buildTicketActions(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CcSpaceXS(),
        const CcIconToken(Icons.trending_up_outlined, size: 16),
        const CcSpaceSM(),
        CcBouncing(
          onTap: onAddInvestment,
          child: const CcIconToken(Icons.add_circle_outline_rounded, size: 20),
        ),
        if (wallets.isNotEmpty) ...[
          const CcSpaceXS(),
          CcTextButton(
            text: el.tr(PrjLocaleKeys.wallet_see_all),
            onTap: onSeeAll,
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return CcSectionEmptyState(
      message: el.tr(PrjLocaleKeys.wallet_investment_empty),
      verticalPadding: 12,
      horizontalPadding: CcPaddingParams.SPACE_LG,
    );
  }

  Widget _buildHorizontalList(BuildContext context) {
    return CcHorizontalFadeScrollView(
      height: context.respDim(listHeight),
      builder: (scrollController) => ListView.builder(
        scrollDirection: Axis.horizontal,
        controller: scrollController,
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_LG),
          vertical: context.respDim(4),
        ),
        itemCount: wallets.length,
        itemBuilder: (context, index) {
          final wallet = wallets[index];
          return Padding(
            padding: EdgeInsets.only(right: context.respDim(12)),
            child: InvestmentWalletPreviewCard(wallet: wallet, onTap: onSeeAll),
          );
        },
      ),
    );
  }
}
