import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../guideline/export_guideline.dart';
import '../get_x/transaction_controller.dart';

extension TransactionTabKindStyle on TransactionTabKind {
  String label(BuildContext context) => switch (this) {
    TransactionTabKind.expense => el.tr(PrjLocaleKeys.transaction_expense_slip),
    TransactionTabKind.income => el.tr(PrjLocaleKeys.transaction_income_slip),
    TransactionTabKind.investment => el.tr(
      PrjLocaleKeys.transaction_investment,
    ),
    TransactionTabKind.borrow => el.tr(PrjLocaleKeys.liability_title),
    TransactionTabKind.lend => el.tr(PrjLocaleKeys.liability_lend),
  };

  Color color(BuildContext context) => switch (this) {
    TransactionTabKind.expense => context.expenseAccent,
    TransactionTabKind.income => context.incomeAccent,
    TransactionTabKind.investment => context.investmentAccent,
    TransactionTabKind.borrow => context.borrowAccent,
    TransactionTabKind.lend => context.lendAccent,
  };
}

/// A "Card-stack Reveal" tab bar implementing Progressive Disclosure.
///
/// High-frequency tabs (Expense, Income) are on the primary card, while
/// low-frequency/locked tabs (Investment, Debt/Loan) are on a secondary card
/// stacked behind. Tapping the card edges swaps their depth with a slide
/// animation.
class TransactionTabBar extends StatelessWidget {
  const TransactionTabBar({
    super.key,
    required this.controller,
    required this.tabController,
    this.showInvestmentBadge = false,
    this.showLiabilityBadge = false,
    this.showLendBadge = false,
  });

  final TransactionController controller;
  final TabController tabController;
  final bool showInvestmentBadge;
  final bool showLiabilityBadge;
  final bool showLendBadge;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: context.respDim(64),
            // Cards span the width this bar is given (inside the page
            // margin), not the screen — correct beside the rail too.
            // The cards are built inside the LayoutBuilder callback, which
            // runs during layout, outside any build-time Obx: wrap them in an
            // Obx so selected-tab / card-stack / badge changes rebuild them.
            child: LayoutBuilder(
              builder: (context, constraints) => Obx(
                () => Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // Back Card (Affordance)
                    _buildCard(
                      context: context,
                      cardWidth: constraints.maxWidth,
                      hasFront: false,
                      hasSecondary: !controller.hasSecondaryCardFront.value,
                      scheme: scheme,
                    ),
                    // Front Card (Interaction)
                    _buildCard(
                      context: context,
                      cardWidth: constraints.maxWidth,
                      hasFront: true,
                      hasSecondary: controller.hasSecondaryCardFront.value,
                      scheme: scheme,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required double cardWidth,
    required bool hasFront,
    required bool hasSecondary,
    required ColorScheme scheme,
  }) {
    final cardHeight = context.respDim(44);

    final tabs = hasSecondary
        ? [
            TransactionTabKind.investment,
            TransactionTabKind.borrow,
            TransactionTabKind.lend,
          ]
        : [TransactionTabKind.expense, TransactionTabKind.income];

    // Animation values
    final double scale = hasFront ? 1.0 : 0.94;
    final double opacity = hasFront ? 1.0 : 0.45;
    final double yOffset = hasFront ? 0 : -context.respDim(8);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 400),
      curve: const Cubic(0.2, 0.8, 0.2, 1.0),
      top: yOffset,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 400),
        curve: const Cubic(0.2, 0.8, 0.2, 1.0),
        scale: scale,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 400),
          curve: const Cubic(0.2, 0.8, 0.2, 1.0),
          opacity: opacity,
          child: IgnorePointer(
            ignoring: !hasFront,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: hasFront
                    ? null
                    : () {
                        controller.toggleCardStack();
                        tabController.animateTo(
                          controller.selectedTabIndex.value,
                        );
                      },
                child: Container(
                  width: cardWidth,
                  height: cardHeight,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: context.brLg,
                    boxShadow: hasFront
                        ? context.raisedShadow
                        : context.themedShadow(
                            const CcShadowToken(
                              opacity: 0.05,
                              blur: 12,
                              offset: Offset(0, 2),
                            ),
                          ),
                  ),
                  padding: EdgeInsets.all(context.respDim(4)),
                  child: _buildActualTabBar(context, tabs, scheme),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActualTabBar(
    BuildContext context,
    List<TransactionTabKind> tabs,
    ColorScheme scheme,
  ) {
    final selectedIndex = controller.selectedTabIndex.value;
    final currentKind = controller
        .visibleTabs[selectedIndex.clamp(0, controller.visibleTabs.length - 1)];

    return Row(
      children: [
        for (final tab in tabs)
          Expanded(
            child: _buildTabItem(context, tab, currentKind == tab, scheme),
          ),
        // Reveal/Back toggle chip at the end of the front card
        _buildToggleAction(context, scheme),
      ],
    );
  }

  Widget _buildTabItem(
    BuildContext context,
    TransactionTabKind kind,
    bool hasSelected,
    ColorScheme scheme,
  ) {
    final hasUnlocked = controller.hasTabUnlocked(kind);
    final activeColor = kind.color(context);

    return CcInteractionWrapper(
      hasEnable: true,
      hasBouncing: true,
      useDebounce: true,
      onTap: () {
        final index = controller.visibleTabs.indexOf(kind);
        controller.setTabIndex(index);
        tabController.animateTo(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hasSelected
              ? activeColor.withOpacity(0.08)
              : Colors.transparent,
          borderRadius: context.brLg,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!hasUnlocked)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: CcPackIcon(
                  Icons.lock_outline_rounded,
                  size: context.respIconSize(baseSize: 12),
                  color: hasSelected
                      ? activeColor.withOpacity(0.6)
                      : scheme.onSurfaceVariant.withOpacity(0.5),
                ),
              ),
            CcText(
              kind.label(context),
              textAlign: TextAlign.center,
              textStyle: context.ccTextTheme.labelMedium?.copyWith(
                fontWeight: hasSelected
                    ? CcTypographyParams.bold
                    : context.popWeight(FontWeight.w600),
                color: hasSelected
                    ? activeColor
                    : scheme.onSurfaceVariant.withOpacity(
                        hasUnlocked ? 1.0 : 0.5,
                      ),
              ),
            ),
            if (kind == TransactionTabKind.investment &&
                showInvestmentBadge &&
                !hasSelected)
              _buildBadge(context),
            if (kind == TransactionTabKind.borrow &&
                showLiabilityBadge &&
                !hasSelected)
              _buildBadge(context),
            if (kind == TransactionTabKind.lend &&
                showLendBadge &&
                !hasSelected)
              _buildBadge(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: PrjGuidelineBadge(size: context.respDim(6), label: null),
    );
  }

  Widget _buildToggleAction(BuildContext context, ColorScheme scheme) {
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
