import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/navigation/coordinator/guideline_task_coordinator.dart';
import 'package:domain_features/core/quick_entry/quick_entry_intent.dart';
import 'package:domain_features/features/budget_limit/presentation/widgets/add_budget_limit_sheet.dart';
import 'package:domain_features/features/liability/presentation/widgets/add_liability_sheet.dart';
import 'package:domain_features/features/transaction/presentation/get_x/transaction_controller.dart';
import 'package:domain_features/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:domain_features/features/wallet/presentation/widgets/add_investment_sheet.dart';
import 'package:domain_features/features/wallet/presentation/widgets/add_liquid_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:injectable/injectable.dart';

import '../contracts/main_tab.dart';
import '../contracts/main_tab_contract.dart';

@LazySingleton(as: GuidelineTaskCoordinator)
class GuidelineTaskCoordinatorImpl implements GuidelineTaskCoordinator {
  GuidelineTaskCoordinatorImpl(this._wallets, this._guideline, this._tabs);

  final WalletRepository _wallets;
  final GuidelineProvider _guideline;
  final MainTabContract _tabs;

  @override
  Future<void> open(BuildContext context, String taskId) async {
    switch (taskId) {
      case 'wallet_balance':
        await _editCashWallet(context);
      case 'budget_limit':
        await _sheet(context, const AddBudgetLimitSheet());
      case 'min_living':
        await _sheet(
          context,
          const AddBudgetLimitSheet(hasFixedPriceInitially: true),
        );
      case 'first_transaction':
        _showForm(QuickEntryIntent.expense);
      // Creating the position or the debt comes first, recording it second.
      case 'investment':
        if (_guideline.hasCreatedFirstInvestment) {
          _showForm(QuickEntryIntent.investment);
        } else {
          await _sheet(context, const AddInvestmentSheet());
        }
      case 'liability':
        if (_guideline.hasCreatedFirstLiability) {
          _showForm(QuickEntryIntent.debt);
        } else {
          await AddLiabilitySheet.show(context);
        }
    }
  }

  /// The cash wallet's edit sheet, or the new wallet sheet without one.
  Future<void> _editCashWallet(BuildContext context) async {
    final result = await _wallets.getWallets();
    WalletEntity? cash;
    result.when((wallets) {
      cash = wallets.where((w) => w.type == WalletType.cash).firstOrNull;
    }, (_) {});
    if (!context.mounted) return;
    await _sheet(context, AddLiquidSheet(wallet: cash));
  }

  Future<void> _sheet(BuildContext context, Widget sheet) =>
      CcAdaptiveBottomSheet.show<void>(context: context, builder: (_) => sheet);

  /// Shows the Transaction tab with the form of [intent] in front. The page
  /// is built by the frame after the switch.
  void _showForm(QuickEntryIntent intent) {
    _tabs.request(MainTab.entry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<TransactionController>()) {
        Get.find<TransactionController>().switchToTabForIntent(intent);
      }
    });
  }
}
