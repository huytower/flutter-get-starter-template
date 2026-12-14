import 'package:cc_sdk_ui/export_cc_sdk_ui.dart' show CcContentPadding;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../liability/presentation/widgets/borrow_form.dart';
import '../../../liability/presentation/widgets/lend_form.dart';
import '../get_x/transaction_controller.dart';
import 'expense_form.dart';
import 'income_form.dart';
import 'investment_form.dart';
import 'prj_level_lock_placeholder.dart';
import 'transaction_tab_bar.dart';

class TransactionTabBarView extends StatelessWidget {
  const TransactionTabBarView({
    super.key,
    required this.controller,
    required this.tabController,
  });

  final TransactionController controller;
  final TabController tabController;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tabs = controller.visibleTabs;
      final selectedIndex = controller.selectedTabIndex.value.clamp(
        0,
        tabs.length - 1,
      );
      final activeColor = tabs[selectedIndex].color(context);
      final topColor = activeColor.withAlpha(5);
      final bottomColor = activeColor.withAlpha(10);

      return Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [topColor, bottomColor],
                ),
              ),
            ),
          ),
          // Forms reserve the inset inside their scroll content so they can
          // pass behind the floating controls. A pinned keypad uses the inset
          // at the viewport edge; SafeArea consumes it for the scroll view.
          SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: controller.hasKeypadOpen.value,
            child: TabBarView(
              controller: tabController,
              children: [for (final tab in tabs) _buildPage(context, tab)],
            ),
          ),
        ],
      );
    });
  }

  Widget _buildPage(BuildContext context, TransactionTabKind tab) {
    final hasUnlocked = controller.hasTabUnlocked(tab);
    if (!hasUnlocked) {
      return CcContentPadding(child: PrjLevelLockPlaceholder(tab: tab));
    }

    return switch (tab) {
      TransactionTabKind.expense => const ExpenseForm(),
      TransactionTabKind.income => const IncomeForm(),
      TransactionTabKind.investment => const InvestmentForm(),
      TransactionTabKind.borrow => const BorrowForm(),
      TransactionTabKind.lend => const LendForm(),
    };
  }
}
