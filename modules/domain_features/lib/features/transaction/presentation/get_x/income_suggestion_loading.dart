part of 'income_form_controller.dart';

extension _IncomeSuggestionLoading on IncomeFormController {
  Future<void> _loadAll() async {
    hasLoadingCategories.value = true;
    hasLoadingUnified.value = true;

    try {
      await _loadCategories();
      await loadSuggestions();
      await _loadRecentIncomes();
      await _rebuildUnifiedItems();
    } catch (_) {
    } finally {
      hasLoadingCategories.value = false;
      hasLoadingUnified.value = false;
    }

    if (hasEditing && editingTransaction != null) {
      _resolveCategoryForEdit(editingTransaction!);
    } else if (unifiedItems.isNotEmpty &&
        selectedCategory.value == null &&
        !hasEditing &&
        quickEntry.quickEntryController.text.isEmpty) {
      final first = unifiedItems.first;
      final cat = getCachedCategoryById(first.categoryId);
      if (cat != null) setCategory(cat);
    }
  }

  Future<void> _loadRecentIncomes() async {
    final result = await _transactionRepository.getTransactions(
      const CcPaginationRequest(page: 1, itemsPerPage: 100),
      type: TransactionType.income,
    );
    result.when((transactions) {
      _recentIncomes = transactions;
    }, (_) {});
  }
}
