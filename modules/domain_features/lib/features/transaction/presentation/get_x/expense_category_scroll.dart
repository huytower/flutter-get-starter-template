import 'package:domain_features/features/budget_limit/export_budget_limit.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/unified_category_item.dart';
import '../widgets/base/category_selection_layout.dart';
import 'transaction_form_controller.dart';

/// Keeps the selected card of the expense category picker in view, and the
/// widget keys the cards are measured with.
mixin ExpenseCategoryScroll on TransactionFormController {
  RxList<UnifiedCategoryItem> get unifiedItems;
  Rx<CategoryEntity?> get selectedCategory;
  Rx<BudgetLimitEntity?> get selectedBudget;
  ScrollController get categoryScrollController;

  final Map<String, GlobalKey> _itemKeys = {};

  GlobalKey getItemKey(int index) {
    if (index < 0 || index >= unifiedItems.length) {
      return GlobalKey(debugLabel: 'expense_item_invalid');
    }
    final itemId = unifiedItems[index].id;
    return _itemKeys.putIfAbsent(
      'expense_$itemId',
      () => GlobalKey(debugLabel: 'expense_item_$itemId'),
    );
  }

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

  int? _pendingScrollIndex;

  void scrollToSelected() {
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

  /// Drops the keys of cards that are no longer in [currentIds].
  void pruneItemKeys(Set<String> currentIds) =>
      _itemKeys.removeWhere((id, key) => !currentIds.contains(id));

  /// After the cards were rebuilt: scrolls to the selected one, or back to the
  /// start when the selection no longer exists.
  void scrollAfterRebuild({required bool selectedStillExists}) {
    if (selectedStillExists) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scrollToSelected();
      });
    } else {
      // Reset scroll to start if selected item no longer exists
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (categoryScrollController.hasClients &&
            categoryScrollController.positions.isNotEmpty) {
          categoryScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }
}
