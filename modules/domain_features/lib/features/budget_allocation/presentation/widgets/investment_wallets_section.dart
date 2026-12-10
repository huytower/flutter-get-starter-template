import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/presentation/widgets/ticket/seam_ticket_section.dart';
import '../../../guideline/export_guideline.dart';
import '../../../wallet/export_wallet.dart';
import 'investment_wallet_preview_card.dart';

/// The investment group of the Budget Allocation page: the [hero] banner, then
/// the investment wallets in a horizontal list, titled by a ticket over the
/// seam between them ([SeamTicketSection]).
class InvestmentWalletsSection extends StatelessWidget {
  const InvestmentWalletsSection({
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

  /// Height of the list, as tall as an investment preview card.
  static const double listHeight = 95;

  @override
  Widget build(BuildContext context) {
    return SeamTicketSection(
      hasHeroBleed: true,
      hero: hero,
      title: el.tr(PrjLocaleKeys.wallet_investments),
      actions: _buildActions(context),
      badge: showGuidelineBadge ? _buildBadge(context) : null,
      body: wallets.isEmpty
          ? _buildEmptyState(context)
          : _buildHorizontalList(context),
    );
  }

  Widget _buildBadge(BuildContext context) {
    final guideline = getIt<GuidelineProvider>();
    return PrjGuidelineBadge(
      size: context.respDim(6),
      label: guideline.bannerDescription,
      labelAbove: false,
      growRight: false,
      onTap: () => guideline.hasDescriptionHidden = true,
      onLabelTap: () => guideline.hasDescriptionHidden = true,
    );
  }

  /// [trend icon] [SM] [add] [see all], after the title.
  Widget _buildActions(BuildContext context) {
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
