part of 'expense_form_controller.dart';

extension _ExpenseCategoryScroll on ExpenseFormController {
  /// Index of the card that represents the current selection, or -1.
  ///
  /// A category that owns a budget is represented in [unifiedItems] by its
  /// budget card alone, so the lookup has to fall back to a category-id match
  /// instead of requiring a non-budget item.
  int _selectedItemIndex() {
    final budget = selectedBudget.value;
    final category = selectedCategory.value;

    if (budget != null) {
      final byBudget = unifiedItems.indexWhere(
        (item) => item.hasBudget && item.budgetId == budget.id,
      );
      if (byBudget != -1) return byBudget;
    }
    if (category != null) {
      return unifiedItems.indexWhere((item) => item.categoryId == category.id);
    }
    return -1;
  }

  void _scrollToSelected() {
    if (unifiedItems.isEmpty) return;
    if (!categoryScrollController.hasClients) return;

    final index = _selectedItemIndex();
    if (index == -1) return;

    _pendingScrollIndex = index;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pendingScrollIndex == index) {
        // Brings the selected card into view by scrolling the category grid
        // to that card's column.
        revealCategoryGridItem(
          scrollController: categoryScrollController,
          index: index,
          itemCount: unifiedItems.length,
        );
      }
    });
  }

  void _resolveCategoryForEdit(TransactionEntity transaction) {
    if (transaction.budgetId != null && transaction.budgetId!.isNotEmpty) {
      final budget = _findBudgetById(transaction.budgetId!);
      if (budget != null) {
        setBudget(budget);
        return;
      }
    }

    if (transaction.categoryId.isNotEmpty) {
      final category = getCachedCategoryById(transaction.categoryId);
      if (category != null) {
        setCategory(category);
        return;
      }
    }

    clearCategorySelection();
  }
}
