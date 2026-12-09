import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../guideline/export_guideline.dart';
import '../get_x/transaction_controller.dart';

/// The chip at the end of the front card that swaps the two stacked cards,
/// with the guideline dot when a task waits on the back card.
class TransactionTabToggleAction extends StatelessWidget {
  const TransactionTabToggleAction({
    super.key,
    required this.controller,
    required this.tabController,
  });

  final TransactionController controller;
  final TabController tabController;

  // Reads Rx state, so it must rebuild on its own, not only with the parent.
  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) {
    final scheme = context.ccColorScheme;
    final guideline = getIt<GuidelineProvider>();
    final bool hasSecondaryFront = controller.hasSecondaryCardFront.value;
    final String? activeTaskId = guideline.currentTaskId;

    // Show badge on reveal icon if there's a task on the back card
    final bool hasBackCardTask =
        activeTaskId == 'investment' ||
        activeTaskId == 'liability' ||
        activeTaskId == 'lend';

    // Show label on the reveal icon ONLY when the back card is NOT in front
    // but the dot stays if there's an active task.
    final bool showLabelOnReveal = !hasSecondaryFront && hasBackCardTask;
    final bool showBadgeOnReveal = !hasSecondaryFront && hasBackCardTask;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CcIconButton.bouncing(
          onTap: () {
            controller.toggleCardStack();
            tabController.animateTo(controller.selectedTabIndex.value);
          },
          icon: CcPackIcon(
            hasSecondaryFront
                ? Icons.keyboard_double_arrow_left_rounded
                : Icons.keyboard_double_arrow_right_rounded,
            size: context.respIconSize(baseSize: 16),
            color: scheme.onSurfaceVariant.withOpacity(0.4),
          ),
        ),
        if (showBadgeOnReveal)
          Positioned(
            top: context.respDim(10),
            right: context.respDim(20),
            child: PrjGuidelineBadge(
              size: context.respDim(6),
              label: showLabelOnReveal ? guideline.bannerDescription : null,
              labelAbove: false,
              growRight: false,
              forceHideLabel: true,
            ),
          ),
      ],
    );
  }
}
