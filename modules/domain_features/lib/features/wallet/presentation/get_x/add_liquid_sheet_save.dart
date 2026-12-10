import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:domain_features/core/domain/entities/wallet_entity.dart';
import 'package:domain_features/core/get_x/prj_get_controller.dart';
import 'package:domain_features/core/presentation/helper/wallet_icon_helper.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import 'wallet_change_effects.dart';
import 'wallet_controller.dart';

/// Saving the add / edit wallet sheet: duplicate-name check, then creating or
/// updating the wallet, refreshing the other screens and confirming.
mixin AddLiquidSheetSave on PrjGetController {
  WalletController get walletController;
  WalletChangeEffects get effects;
  WalletEntity? get editedWallet;
  TextEditingController get nameController;
  RxString get amountStr;
  RxString get newType;
  RxString get currencyCode;
  Rxn<CategoryEntity> get selectedInvestmentCategory;
  RxnString get nameError;
  RxBool get hasSubmitting;
  bool get hasEditing;
  bool get hasNameLocked;
  bool get balanceLocked;

  Future<void> save(BuildContext context) async {
    if (hasSubmitting.value) return;
    hasSubmitting.value = true;

    final name = hasNameLocked
        ? editedWallet!.name
        : nameController.text.trim();
    final balance = int.tryParse(amountStr.value) ?? 0;
    final wallet = editedWallet;

    // Check for duplicate names (excluding current wallet if editing)
    final hasDuplicate =
        !hasNameLocked &&
        walletController.wallets.any(
          (w) =>
              w.name.trim().toLowerCase() == name.toLowerCase() &&
              w.id != wallet?.id,
        );

    if (hasDuplicate) {
      nameError.value = el.tr(PrjLocaleKeys.wallet_name_duplicate_error);
      hasSubmitting.value = false;
      return;
    }

    try {
      if (wallet != null) {
        final int targetBalance;
        if (balanceLocked) {
          if (wallet.currencyCode.toUpperCase() ==
              currencyCode.value.toUpperCase()) {
            targetBalance = wallet.balance;
          } else {
            final conv = await walletController.conversionService.convertAmount(
              amount: wallet.balance,
              fromCurrency: wallet.currencyCode,
              toCurrency: currencyCode.value,
            );
            targetBalance = conv.tryGetSuccess() ?? wallet.balance;
          }
        } else {
          targetBalance = balance;
        }

        await walletController.updateWallet(
          WalletEntity(
            id: wallet.id,
            name: name,
            balance: targetBalance,
            iconCode:
                newType.value == WalletType.investment &&
                    selectedInvestmentCategory.value != null
                ? selectedInvestmentCategory.value!.iconCode
                : wallet.iconCode,
            type: wallet.type,
            createdAt: wallet.createdAt,
            updatedAt: DateTime.now(),
            categoryId: newType.value == WalletType.investment
                ? selectedInvestmentCategory.value?.id
                : wallet.categoryId,
            currencyCode: currencyCode.value,
          ),
        );
      } else {
        walletController.errorMessage.value = '';
        await walletController.addWallet(
          name: name,
          initialBalance: balance,
          iconCode:
              newType.value == WalletType.investment &&
                  selectedInvestmentCategory.value != null
              ? selectedInvestmentCategory.value!.iconCode
              : walletIconFor(newType.value).codePoint,
          type: newType.value,
          categoryId: newType.value == WalletType.investment
              ? selectedInvestmentCategory.value?.id
              : null,
        );

        if (walletController.errorMessage.value.isNotEmpty) {
          if (context.mounted) {
            CcSnackBarHelper.showErrorSnackBar(
              context: context,
              message: walletController.errorMessage.value,
            );
          }
          return;
        }
      }

      if (context.mounted) {
        // Refresh related controllers immediately to reflect memory changes
        walletController.loadWallets();
        await effects.afterSheetSaved(created: !hasEditing);

        if (!context.mounted) return;
        Navigator.pop(context);
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: hasEditing
              ? el.tr(PrjLocaleKeys.wallet_updated_success)
              : el.tr(PrjLocaleKeys.wallet_added_success),
        );
        if (!hasEditing && context.mounted) {
          effects.promptGuestSignIn(context);
        }
      }
    } catch (e) {
      if (context.mounted) {
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(PrjLocaleKeys.app_error_general),
        );
      }
    } finally {
      hasSubmitting.value = false;
    }
  }
}
