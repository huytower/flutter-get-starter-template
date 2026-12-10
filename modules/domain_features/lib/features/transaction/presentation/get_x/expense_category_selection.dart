import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/budget_limit/export_budget_limit.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:get/get.dart';

import '../models/unified_category_item.dart';

import 'expense_category_scroll.dart';
import 'transaction_form_controller.dart';

/// Which category or budget the expense form has selected, and how a
/// suggestion, an edit or a quick entry changes it. A category that owns a
/// budget is picked through the budget card.
mixin ExpenseCategorySelection
    on TransactionFormController, ExpenseCategoryScroll {
  CategoryEntity? getCachedCategoryById(String id);

  BudgetLimitEntity? findBudgetById(String id) {
    return budgets.firstWhereOrNull((b) => b.budget.id == id)?.budget;
  }

  List<BudgetLimitStatsEntity> get budgets {
    if (Get.isRegistered<BudgetLimitController>()) {
      return Get.find<BudgetLimitController>().budgets;
    }
    return [];
  }

  void resolveCategoryForEdit(TransactionEntity transaction) {
    if (transaction.budgetId != null && transaction.budgetId!.isNotEmpty) {
      final budget = findBudgetById(transaction.budgetId!);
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

  @override
  void applyResolvedCategory(CategoryEntity category) {
    // Determine budget match first before updating Rx values so scrollToSelected evaluates correctly
    final budgetMatch = unifiedItems.firstWhereOrNull(
      (item) => item.hasBudget && item.categoryId == category.id,
    );
    final targetBudget = budgetMatch != null
        ? findBudgetById(budgetMatch.budgetId!)
        : null;
    final hasCategorySame = selectedCategory.value?.id == category.id;
    final hasBudgetSame = selectedBudget.value?.id == targetBudget?.id;

    selectedBudget.value = targetBudget;
    selectedCategory.value = category;

    // If both values were already identical, everAll will not fire; ensure card visibility
    if (hasCategorySame && hasBudgetSame) {
      scrollToSelected();
    }
  }

  @override
  void clearCategorySelection() {
    selectedCategory.value = null;
    selectedBudget.value = null;
  }

  void setCategory(CategoryEntity category) {
    final hasCategorySame = selectedCategory.value?.id == category.id;
    selectedCategory.value = category;
    selectedBudget.value = null;

    // Prefer the most recently used budget for this category if multiple exist
    final budgetMatch = unifiedItems.firstWhereOrNull(
      (item) => item.hasBudget && item.categoryId == category.id,
    );
    if (budgetMatch != null) {
      selectedBudget.value = findBudgetById(budgetMatch.budgetId!);
    }

    pendingPrefillCategoryId.value = null;
    if (hasCategorySame && selectedBudget.value == null) {
      scrollToSelected();
    }
  }

  void setBudget(BudgetLimitEntity budget) {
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
      scrollToSelected();
    }
  }

  /// Selects what a suggested category id stands for: its budget card if it
  /// has one, otherwise the category itself.
  void resolvePrefilledCategory(String? categoryId) {
    if (categoryId != null && categoryId.isNotEmpty) {
      // 1. Try to find a budget for this category first (highest priority)
      final budgetMatch = unifiedItems.firstWhereOrNull(
        (item) => item.hasBudget && item.categoryId == categoryId,
      );
      if (budgetMatch != null) {
        final budget = findBudgetById(budgetMatch.budgetId!);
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
  }

  /// Re-resolves the budget of the selected category from the freshly built
  /// [items]; a rebuild can drop it while keeping the category.
  void restoreBudgetForSelectedCategory(List<UnifiedCategoryItem> items) {
    final currentCategory = selectedCategory.value;
    if (currentCategory != null && selectedBudget.value == null) {
      final budgetMatch = items.firstWhereOrNull(
        (i) => i.hasBudget && i.categoryId == currentCategory.id,
      );
      if (budgetMatch != null) {
        selectedBudget.value = findBudgetById(budgetMatch.budgetId!);
      }
    }
  }

  /// Selects the first (most recently used) card.
  void selectFirstCard() {
    final first = unifiedItems.first;
    if (first.hasBudget) {
      final budget = findBudgetById(first.budgetId!);
      if (budget != null) setBudget(budget);
    } else {
      final cat = getCachedCategoryById(first.categoryId);
      if (cat != null) setCategory(cat);
    }
  }
}
