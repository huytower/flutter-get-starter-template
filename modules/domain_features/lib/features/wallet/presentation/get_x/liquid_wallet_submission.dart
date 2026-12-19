part of 'add_liquid_sheet_controller.dart';

extension _LiquidWalletSubmission on AddLiquidSheetController {
  Future<void> _save(BuildContext context) async {
    if (hasSubmitting.value) return;
    hasSubmitting.value = true;

    final name = hasNameLocked ? _wallet!.name : nameController.text.trim();
    final balance = int.tryParse(amountStr.value) ?? 0;
    final wallet = _wallet;

    // Check for duplicate names (excluding current wallet if editing)
    final hasDuplicate =
        !hasNameLocked &&
        _walletController.wallets.any(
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
            final conv = await _walletController.conversionService
                .convertAmount(
                  amount: wallet.balance,
                  fromCurrency: wallet.currencyCode,
                  toCurrency: currencyCode.value,
                );
            targetBalance = conv.tryGetSuccess() ?? wallet.balance;
          }
        } else {
          targetBalance = balance;
        }

        await _walletController.updateWallet(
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
            cardType: cardType.value,
            displayOrder: wallet.displayOrder,
            createdAt: wallet.createdAt,
            updatedAt: DateTime.now(),
            categoryId: newType.value == WalletType.investment
                ? selectedInvestmentCategory.value?.id
                : wallet.categoryId,
            currencyCode: currencyCode.value,
          ),
        );
      } else {
        _walletController.errorMessage.value = '';
        await _walletController.addWallet(
          name: name,
          initialBalance: balance,
          iconCode:
              newType.value == WalletType.investment &&
                  selectedInvestmentCategory.value != null
              ? selectedInvestmentCategory.value!.iconCode
              : walletIconFor(newType.value).codePoint,
          type: newType.value,
          cardType: cardType.value,
          categoryId: newType.value == WalletType.investment
              ? selectedInvestmentCategory.value?.id
              : null,
        );

        if (_walletController.errorMessage.value.isNotEmpty) {
          if (context.mounted) {
            CcSnackBarHelper.showErrorSnackBar(
              context: context,
              message: _walletController.errorMessage.value,
            );
          }
          return;
        }
      }

      if (context.mounted) {
        // Refresh related controllers immediately to reflect memory changes
        _walletController.loadWallets();
        await _effects.afterSheetSaved(created: !hasEditing);

        if (!context.mounted) return;
        Navigator.pop(context);
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: hasEditing
              ? el.tr(PrjLocaleKeys.wallet_updated_success)
              : el.tr(PrjLocaleKeys.wallet_added_success),
        );
        if (!hasEditing && context.mounted) {
          _effects.promptGuestSignIn(context);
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
