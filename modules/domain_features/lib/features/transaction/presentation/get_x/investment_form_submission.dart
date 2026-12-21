part of 'investment_form_controller.dart';

extension _InvestmentFormSubmission on InvestmentFormController {
  Future<void> _performSubmitForm(BuildContext context) async {
    if (hasSubmitting.value || !canSubmit) {
      return;
    }
    hasSubmitting.value = true;

    CategoryEntity? category = selectedCategory.value;
    if (category == null && selectedInvestmentWalletId.value != null) {
      final wallet = mergedItems.whereType<WalletEntity>().firstWhereOrNull(
        (w) => w.id == selectedInvestmentWalletId.value,
      );
      if (wallet != null && wallet.categoryId != null) {
        final catResult = await _getCategories();
        category = catResult.tryGetSuccess()?.firstWhereOrNull(
          (c) => c.id == wallet.categoryId,
        );
      }
    }

    if (category == null) {
      hasSubmitting.value = false;
      if (context.mounted) {
        CcSnackBarHelper.showErrorSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.transaction_validation_category_required,
          ),
        );
      }
      return;
    }

    final params = CreateInvestmentTransactionParams(
      direction: direction.value,
      liquidWalletId: selectedWalletId.value,
      investmentWalletId: hasAddingNewItem.value
          ? null
          : selectedInvestmentWalletId.value,
      newItemName: hasAddingNewItem.value ? newItemName.value.trim() : null,
      categoryId: category.id,
      categoryLabel: el.tr(category.nameKey),
      categoryIconCode: category.iconCode,
      categoryIconFamily: category.iconFamily,
      amount: int.tryParse(amountStr.value) ?? 0,
      note: composeNote(),
      date: date.value,
    );

    final result = await _createInvestmentTransaction.call(params);
    hasSubmitting.value = false;

    result.when(
      (investmentWallet) async {
        final parentController = Get.find<TransactionController>();
        final now = DateTime.now();
        final updatedWallet = investmentWallet.copyWith(updatedAt: now);

        final idx = parentController.wallets.indexWhere(
          (w) => w.id == updatedWallet.id,
        );
        if (idx >= 0) {
          parentController.wallets[idx] = updatedWallet;
        } else {
          parentController.wallets.add(updatedWallet);
        }

        final settings = await _getProfileSettings();
        final amount = int.tryParse(amountStr.value) ?? 0;
        final savedAmount = MoneyFormatter.formatWithSymbol(
          amount,
          currencyCode: settings.currencyCode,
        );
        if (!context.mounted) return;
        CcSnackBarHelper.showSuccessSnackBar(
          context: context,
          message: el.tr(
            PrjLocaleKeys.transaction_investment_saved,
            namedArgs: {'amount': savedAmount},
          ),
        );

        await resetForm();
        selectInvestmentWallet(updatedWallet);
        await refreshParent();

        // Complete the investment guideline task
        if (_guidelineProvider.hasAvailable) {
          _guidelineProvider.completeTask('investment');
        }
        if (context.mounted) {
          unawaited(getIt<GuestLoginPromptService>().maybeShow(context));
        }
      },
      (error) => CcSnackBarHelper.showErrorSnackBar(
        context: context,
        message: el.tr(error.message),
      ),
    );
  }
}
