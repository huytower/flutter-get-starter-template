part of 'expense_form_controller.dart';

extension _ExpenseCategorySelection on ExpenseFormController {
  void _doApplyResolvedCategory(CategoryEntity category) {
    // Determine budget match first before updating Rx values so _scrollToSelected evaluates correctly
    final budgetMatch = unifiedItems.firstWhereOrNull(
      (item) => item.hasBudget && item.categoryId == category.id,
    );
    final targetBudget = budgetMatch != null
        ? _findBudgetById(budgetMatch.budgetId!)
        : null;
    final hasCategorySame = selectedCategory.value?.id == category.id;
    final hasBudgetSame = selectedBudget.value?.id == targetBudget?.id;

    selectedBudget.value = targetBudget;
    selectedCategory.value = category;

    // If both values were already identical, everAll will not fire; ensure card visibility
    if (hasCategorySame && hasBudgetSame) {
      _scrollToSelected();
    }
  }

  Future<void> _doOnReset() async {
    selectedCategory.value = null;
    selectedBudget.value = null;
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _lastBillMatch = null;
    _dismissedLocationMatchId = null;
    quickEntry.resetQuickEntry();
    refreshTimeBasedSuggestion();
    categoryKey.value++;
    await _rebuildUnifiedItems();
  }

  void _doSetCategory(CategoryEntity category) {
    final hasCategorySame = selectedCategory.value?.id == category.id;
    selectedCategory.value = category;
    selectedBudget.value = null;

    // Prefer the most recently used budget for this category if multiple exist
    final budgetMatch = unifiedItems.firstWhereOrNull(
      (item) => item.hasBudget && item.categoryId == category.id,
    );
    if (budgetMatch != null) {
      selectedBudget.value = _findBudgetById(budgetMatch.budgetId!);
    }

    pendingPrefillCategoryId.value = null;
    if (hasCategorySame && selectedBudget.value == null) {
      _scrollToSelected();
    }
  }

  void _doSetBudget(BudgetLimitEntity budget) {
    final hasBudgetSame = selectedBudget.value?.id == budget.id;
    selectedBudget.value = budget;
    // When a budget is picked, its category is automatically selected
    final category = getCachedCategoryById(budget.categoryId);
    if (category != null) {
      selectedCategory.value = category;
    }
    pendingPrefillCategoryId.value = null;
    categoryKey.value++;
    if (hasBudgetSame) {
      _scrollToSelected();
    }
  }

  void _clearExpenseAccountState() {
    selectedCategory.value = null;
    selectedBudget.value = null;
    unifiedItems.clear();
    _cachedCategories.clear();
    _recentExpenses = [];
    merchantMatchSuggestion.value = null;
    locationMatchSuggestion.value = null;
    billMatchSuggestion.value = null;
    _lastLocationMatch = null;
    _lastBillMatch = null;
    _currentLat = null;
    _currentLng = null;
    _merchantMatcher = MerchantMatcher(const []);
    _merchantMatchDebounce?.cancel();
    _lastRecordedCatTime.clear();
    _lastRecordedBudgetTime.clear();
    pendingPrefillCategoryId.value = null;
    timeBasedSuggestedCategoryId = null;
    _locationSuggestionLoaded = false;
  }
}
