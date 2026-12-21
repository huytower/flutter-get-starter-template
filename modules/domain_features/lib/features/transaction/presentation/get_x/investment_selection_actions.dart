part of 'investment_form_controller.dart';

extension _InvestmentSelectionActions on InvestmentFormController {
  Future<void> _performLoadSuggestions() async {
    final settings = await _getProfileSettings();
    currencyCode.value = settings.currencyCode;
    final suggestions = MoneyConstants.getInvestmentSuggestions(
      settings.birthYear,
      currencyCode: currencyCode.value,
    );
    quickAmounts.assignAll(suggestions);
  }

  Future<void> _performOnReset() async {
    selectedCategory.value = null;
    categoryKey.value++;
    selectedInvestmentWalletId.value = null;
    hasAddingNewItem.value = false;
    newItemName.value = '';
    newItemNameController.clear();
    await _recomputeMergedItems();
    quickEntry.resetQuickEntry();
  }

  void _performSelectInvestmentWallet(WalletEntity wallet) {
    selectedInvestmentWalletId.value = wallet.id;
    hasAddingNewItem.value = false;

    final categories = _cachedCategories.toList();
    CategoryEntity? matched;
    if (wallet.categoryId != null) {
      matched = categories.firstWhereOrNull((c) => c.id == wallet.categoryId);
    }

    if (matched == null) {
      final investmentCats = categories
          .where((c) => c.type == CategoryType.investment)
          .toList();
      if (investmentCats.length == 1) {
        matched = investmentCats.first;
      }
    }

    if (matched != null) selectedCategory.value = matched;
  }

  void _performSelectInvestmentCategory(CategoryEntity category) {
    selectedCategory.value = category;
    selectedInvestmentWalletId.value = null;
    hasAddingNewItem.value = true;
    newItemName.value = el.tr(category.nameKey);
    newItemNameController.text = newItemName.value;
  }

  void _performSetDirection(InvestmentDirection value) {
    if (direction.value == value) return;
    direction.value = value;
    _recomputeMergedItems();
    if (value == InvestmentDirection.returnProfit) {
      // Logic for return profit: must pick existing asset if available
      if (hasAddingNewItem.value || selectedInvestmentWalletId.value == null) {
        final firstAsset = mergedItems
            .whereType<WalletEntity>()
            .firstWhereOrNull((_) => true);
        if (firstAsset != null) selectInvestmentWallet(firstAsset);
      }
    }
  }

  void _performSetCategory(CategoryEntity category) {
    selectInvestmentCategory(category);
  }

  void _performSelectInvestmentItem(String walletId) {
    final asset = mergedItems.whereType<WalletEntity>().firstWhereOrNull(
      (w) => w.id == walletId,
    );
    if (asset != null) selectInvestmentWallet(asset);
  }

  void _performClearCategorySelection() {
    selectedCategory.value = null;
    selectedInvestmentWalletId.value = null;
    hasAddingNewItem.value = false;
  }

  void _performSetNewItemName(String value) {
    newItemName.value = value;
  }
}
