import 'package:auto_route/auto_route.dart';
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../../core/navigation/domain_router.gr.dart';
import '../../../../core/presentation/widgets/ticket/seam_ticket_section.dart';
import '../../../guideline/export_guideline.dart';
import '../../../wallet/export_wallet.dart';

/// The liquid group of the Budget Allocation page: the [hero] banner, then the
/// wallet strip, titled by a ticket over the seam between them
/// ([SeamTicketSection]) that also holds add and see all.
class LiquidWalletsSection extends StatelessWidget {
  const LiquidWalletsSection({
    required this.hero,
    required this.wallets,
    required this.onAddWallet,
    this.titleKey = PrjLocaleKeys.wallet_your_wallets,
    this.showAddButton = true,
    this.emptyMessageKey,
    this.showGuidelineBadge = false,
    this.badgeColor,
    super.key,
  });

  /// The banner above the strip; the ticket overlaps its bottom edge.
  final Widget hero;
  final List<WalletEntity> wallets;
  final VoidCallback onAddWallet;
  final String titleKey;
  final bool showAddButton;
  final String? emptyMessageKey;
  final bool showGuidelineBadge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return SeamTicketSection(
      hasHeroBleed: true,
      hero: hero,
      title: el.tr(titleKey),
      actions: _buildActions(context),
      badge: showGuidelineBadge ? _buildBadge(context) : null,
      // The ticket covers the top of the strip: keep it off the cards.
      body: Padding(
        padding: EdgeInsets.only(top: context.respDim(4)),
        child: CcSymmetricPadding(
          horizontal: CcPaddingParams.SPACE_LG,
          child: WalletStripCard(
            wallets: wallets,
            emptyMessageKey: emptyMessageKey,
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(BuildContext context) {
    return PrjGuidelineBadge(
      size: context.respDim(6),
      label: getIt<GuidelineProvider>().bannerDescription,
      labelAbove: false,
      growRight: false,
    );
  }

  /// [wallet icon] [SM] [add] [see all], after the title.
  Widget _buildActions(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CcSpaceXS(),
        const CcIconToken(Icons.account_balance_wallet_outlined, size: 16),
        const CcSpaceSM(),
        if (showAddButton)
          CcBouncing(
            onTap: onAddWallet,
            child: const CcIconToken(
              Icons.add_circle_outline_rounded,
              size: 20,
            ),
          ),
        if (wallets.isNotEmpty) ...[
          const CcSpaceXS(),
          CcTextButton(
            text: el.tr(PrjLocaleKeys.wallet_see_all),
            onTap: () => context.router.push(const LiquidWalletListRoute()),
          ),
        ],
      ],
    );
  }
}
