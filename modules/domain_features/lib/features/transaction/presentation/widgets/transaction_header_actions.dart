import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../liability/presentation/get_x/borrow_form_controller.dart';
import '../../../liability/presentation/get_x/lend_form_controller.dart';
import '../../../liability/presentation/get_x/liability_base_form_controller.dart';
import '../../domain/entities/investment_direction.dart';
import '../get_x/investment_form_controller.dart';
import '../get_x/transaction_controller.dart';

class TransactionHeaderActions extends StatelessWidget {
  const TransactionHeaderActions({
    super.key,
    required this.controller,
    this.onSubmit,
    this.onOpenReport,
  });

  final TransactionController controller;
  final VoidCallback? onSubmit;
  final VoidCallback? onOpenReport;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSubmitButton(context),
        ValueListenableBuilder<bool>(
          valueListenable: controller.hasQuickEntryBusy,
          builder: (context, hasBusy, _) =>
              hasBusy ? const SizedBox.shrink() : const CcSpaceXS(),
        ),
        _buildReportButton(context),
      ],
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    return Obx(() {
      final selectedIndex = controller.selectedTabIndex.value;
      final tabs = controller.visibleTabs;
      if (selectedIndex < 0 || selectedIndex >= tabs.length) {
        return const SizedBox.shrink();
      }
      final tabKind = tabs[selectedIndex];
      final activeColor = _getTabColor(context, tabKind);
      final icon = _getTabIcon(tabKind);

      return CcIconButton.bouncing(
        onTap: onSubmit ?? () {},
        backgroundColor: context.ccColorScheme.onPrimary.withAlpha(10),
        height: context.respDim(30),
        width: context.respDim(30),
        icon: PrjStyleIcon(
          popIcon: icon == Icons.arrow_circle_up
              ? PrjPopIcons.arrowUp
              : PrjPopIcons.arrowDown,
          popSize: context.respIconSize(baseSize: 28),
          accentColor: activeColor,
          child: CcPackIcon(
            icon,
            size: context.respIconSize(baseSize: 28),
            color: activeColor.withValues(alpha: 85),
          ),
        ),
      );
    });
  }

  /// Steps aside while a quick entry listens or parses.
  Widget _buildReportButton(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.hasQuickEntryBusy,
      builder: (context, hasBusy, child) =>
          hasBusy ? const SizedBox.shrink() : child!,
      child: _buildReportIcon(context),
    );
  }

  Widget _buildReportIcon(BuildContext context) {
    return CcIconButton.bouncing(
      onTap: onOpenReport ?? () {},
      icon: PrjStyleIcon(
        popIcon: PrjPopIcons.chart,
        popSize: context.respIconSize(baseSize: 31),
        child: CcPackIcon(
          Icons.bar_chart_rounded,
          size: context.respIconSize(baseSize: 28),
          color: context.ccColorScheme.primary.withValues(alpha: 85),
        ),
      ),
      tooltip: el.tr(PrjLocaleKeys.report_title),
    );
  }

  static Color _getTabColor(BuildContext context, TransactionTabKind tab) {
    return switch (tab) {
      TransactionTabKind.expense => context.expenseAccent,
      TransactionTabKind.income => context.incomeAccent,
      TransactionTabKind.investment => context.investmentAccent,
      TransactionTabKind.borrow => context.borrowAccent,
      TransactionTabKind.lend => context.lendAccent,
    };
  }

  static IconData _getTabIcon(TransactionTabKind tab) {
    switch (tab) {
      case TransactionTabKind.expense:
        return Icons.arrow_circle_down;
      case TransactionTabKind.income:
        return Icons.arrow_circle_up;
      case TransactionTabKind.investment:
        if (Get.isRegistered<InvestmentFormController>()) {
          final c = Get.find<InvestmentFormController>();
          return c.direction.value == InvestmentDirection.contribute
              ? Icons.arrow_circle_down
              : Icons.arrow_circle_up;
        }
        return Icons.arrow_circle_down;
      case TransactionTabKind.borrow:
        if (Get.isRegistered<BorrowFormController>()) {
          final c = Get.find<BorrowFormController>();
          return c.action.value == LiabilityDirectionForm.decrease
              ? Icons.arrow_circle_down
              : Icons.arrow_circle_up;
        }
        return Icons.arrow_circle_up;
      case TransactionTabKind.lend:
        if (Get.isRegistered<LendFormController>()) {
          final c = Get.find<LendFormController>();
          return c.action.value == LiabilityDirectionForm.decrease
              ? Icons.arrow_circle_up
              : Icons.arrow_circle_down;
        }
        return Icons.arrow_circle_down;
    }
  }
}
