import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../../../wallet/presentation/widgets/add_investment_sheet.dart';
import '../../../wallet/presentation/widgets/add_liquid_sheet.dart';
import '../widgets/edit_wallet_sheet.dart';
import 'budget_allocation_controller.dart';

/// The wallet row actions of the budget allocation page: edit, delete (with
/// confirmation) and the delete outcome message.
extension BudgetAllocationWalletActions on BudgetAllocationController {
  void openWalletActions(BuildContext context, WalletEntity wallet) {
    EditWalletSheet.show(
      context,
      wallet: wallet,
      onEdit: () => wallet.type == WalletType.investment
          ? _editInvestment(context, wallet)
          : _editWallet(context, wallet),
      onDelete: () => _confirmDelete(context, wallet),
    );
  }

  void _editWallet(BuildContext context, WalletEntity wallet) {
    CcAdaptiveBottomSheet.show<void>(
      context: context,
      builder: (_) => AddLiquidSheet(wallet: wallet),
    );
  }

  void _editInvestment(BuildContext context, WalletEntity wallet) {
    CcAdaptiveBottomSheet.show<void>(
      context: context,
      builder: (_) => AddInvestmentSheet(wallet: wallet),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WalletEntity wallet) async {
    final confirmed = await CcConfirmSheet.show(
      context,
      icon: Icons.delete_outline_rounded,
      title: el.tr(PrjLocaleKeys.wallet_delete_title),
      message: el.tr(PrjLocaleKeys.wallet_delete_confirm_msg),
      confirmLabel: el.tr(PrjLocaleKeys.common_delete),
    );
    if (!confirmed) return;
    final outcome = await walletController.deleteWallet(wallet.id);
    if (!context.mounted) return;
    _handleDeleteOutcome(context, outcome);
  }

  void _handleDeleteOutcome(BuildContext context, WalletDeleteOutcome outcome) {
    switch (outcome) {
      case WalletDeleteOutcome.success:
        financialRefresh.refreshReconciliationBalances();
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: el.tr(PrjLocaleKeys.common_done),
        );
        break;
      case WalletDeleteOutcome.notEmpty:
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(PrjLocaleKeys.wallet_delete_error_not_empty),
        );
        break;
      case WalletDeleteOutcome.protected:
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(PrjLocaleKeys.wallet_delete_error_protected),
        );
        break;
      case WalletDeleteOutcome.error:
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: walletController.errorMessage.value.isNotEmpty
              ? walletController.errorMessage.value
              : el.tr(PrjLocaleKeys.app_error_general),
        );
        break;
    }
  }
}
