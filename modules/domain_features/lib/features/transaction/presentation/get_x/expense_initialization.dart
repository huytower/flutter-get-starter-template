part of 'expense_form_controller.dart';

extension _ExpenseInitialization on ExpenseFormController {
  void _initializeExpense() {
    _loadAll();

    noteController.addListener(_onNoteChanged);
    quickEntry.initQuickEntry();
    // Location suggestions refresh when the app resumes.
    WidgetsBinding.instance.addObserver(this);
    ever(CurrencyConstants.onCurrencyChanged, (_) => loadSuggestions());

    // Handle AI category suggestions by resolving to a budget or category
    ever(pendingPrefillCategoryId, (String? categoryId) {
      if (categoryId != null && categoryId.isNotEmpty) {
        // 1. Try to find a budget for this category first (highest priority)
        final budgetMatch = unifiedItems.firstWhereOrNull(
          (item) => item.hasBudget && item.categoryId == categoryId,
        );
        if (budgetMatch != null) {
          final budget = _findBudgetById(budgetMatch.budgetId!);
          if (budget != null) {
            setBudget(budget);
            return;
          }
        }

        // 2. Fallback: Select the base category if no budget exists
        final cat = getCachedCategoryById(categoryId);
        if (cat != null) {
          setCategory(cat);
          return;
        }
      }
    });

    if (Get.isRegistered<BudgetLimitController>()) {
      ever(
        Get.find<BudgetLimitController>().budgets,
        (_) => _rebuildUnifiedItems(),
      );
    }

    // Refresh when language changes to re-evaluate budget name translations
    ever(
      CategorySettingsController.onCategoriesChanged,
      (_) => _rebuildUnifiedItems(),
    );

    // Auto-scroll when selection changes
    everAll([selectedCategory, selectedBudget], (_) => _scrollToSelected());
  }
}
