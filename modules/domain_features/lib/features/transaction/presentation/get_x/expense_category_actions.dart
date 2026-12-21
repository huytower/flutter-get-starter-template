part of 'expense_form_controller.dart';

extension _ExpenseCategoryActions on ExpenseFormController {
  Future<void> _rebuildUnifiedItems() async {
    // Track selected items before rebuild to preserve scroll position
    final selectedCategoryId = selectedCategory.value?.id;
    final selectedBudgetId = selectedBudget.value?.id;

    final result = await _getCategories();
    final allCats = result.tryGetSuccess() ?? [];
    final expenseCats = allCats
        .where((c) => c.type == CategoryType.expense && c.hasEnabled)
        .toList();

    List<BudgetLimitStatsEntity> currentBudgets = [];
    if (Get.isRegistered<BudgetLimitController>()) {
      currentBudgets = Get.find<BudgetLimitController>().budgets;
    } else {
      final statsResult = await _getBudgetStats.call();
      currentBudgets = statsResult.tryGetSuccess() ?? [];
    }

    // Check if selected category/budget still exists and is enabled
    final selectedCategoryStillExists = expenseCats.any(
      (c) => c.id == selectedCategoryId,
    );
    final selectedBudgetStillExists = currentBudgets.any(
      (b) => b.budget.id == selectedBudgetId,
    );

    if (!selectedCategoryStillExists && selectedCategoryId != null) {
      selectedCategory.value = null;
    }
    if (!selectedBudgetStillExists && selectedBudgetId != null) {
      selectedBudget.value = null;
    }

    // Clear old keys that are no longer in the new list
    final newIds = <String>{};
    for (final c in expenseCats) {
      newIds.add('cat_${c.id}');
    }
    for (final b in currentBudgets) {
      newIds.add('budget_${b.budget.id}');
    }
    _itemKeys.removeWhere((id, key) => !newIds.contains(id));

    // Map of CategoryID -> Last used Date
    // Map of BudgetID -> Last used Date
    final lastUsedCat = <String, DateTime>{};
    final lastUsedBudget = <String, DateTime>{};

    for (final tx in _recentExpenses) {
      final txTime = DateTime.fromMicrosecondsSinceEpoch(
        int.tryParse(tx.id.split('_').first) ?? tx.date.microsecondsSinceEpoch,
      );
      if (tx.categoryId.isNotEmpty) {
        final current = lastUsedCat[tx.categoryId];
        if (current == null || txTime.isAfter(current)) {
          lastUsedCat[tx.categoryId] = txTime;
        }
      }
      if (tx.budgetId != null && tx.budgetId!.isNotEmpty) {
        final current = lastUsedBudget[tx.budgetId!];
        if (current == null || txTime.isAfter(current)) {
          lastUsedBudget[tx.budgetId!] = txTime;
        }
      }
    }

    _lastRecordedCatTime.forEach((catId, time) {
      final current = lastUsedCat[catId];
      if (current == null || time.isAfter(current)) {
        lastUsedCat[catId] = time;
      }
    });
    _lastRecordedBudgetTime.forEach((budgetId, time) {
      final current = lastUsedBudget[budgetId];
      if (current == null || time.isAfter(current)) {
        lastUsedBudget[budgetId] = time;
      }
    });

    final items = <UnifiedCategoryItem>[];
    final budgetCategoryIds = <String>{};

    // Tie-breaking order when lastActivityAt is the same (i.e. no history yet):
    // the life-stage order for the user's birth year, so a first-time user sees
    // the categories people of their age actually record first. Categories not
    // in that list (e.g. custom ones) follow in seed order.
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    final ageOrder = CategoryAgeOrder.expenseOrder(settings.birthYear);
    final seedIndexMap = <String, int>{};
    for (int i = 0; i < expenseCats.length; i++) {
      final ageIndex = ageOrder.indexOf(expenseCats[i].nameKey);
      seedIndexMap[expenseCats[i].id] = ageIndex >= 0
          ? ageIndex
          : ageOrder.length + i;
    }

    // Add Budgets (deduplicated by categoryId so each category appears at most ONCE)
    for (final b in currentBudgets) {
      if (budgetCategoryIds.contains(b.budget.categoryId)) {
        continue; // Skip duplicate budget limits for the same category
      }
      budgetCategoryIds.add(b.budget.categoryId);
      // Use DateTime(2000) as fallback if no activity, since Entity lacks updatedAt
      final lastActivity = lastUsedBudget[b.budget.id] ?? DateTime(2000);

      String? nameKey;
      String? customName;
      final category = expenseCats.firstWhereOrNull(
        (c) => c.id == b.budget.categoryId,
      );

      // If the budget name matches the default for its category in any
      // supported language, and the user hasn't customized it, we mark it
      // for translation in the UI.
      if (category != null &&
          BudgetNameHelper.hasDefaultName(
            b.budget.name,
            key: category.nameKey,
          )) {
        nameKey = category.nameKey;
      } else {
        customName = b.budget.name;
      }

      items.add(
        UnifiedCategoryItem(
          id: 'budget_${b.budget.id}',
          budgetId: b.budget.id,
          categoryId: b.budget.categoryId,
          nameKey: nameKey,
          customName: customName,
          categoryNameKey: category?.nameKey,
          iconCode: b.iconCode,
          iconFamily: b.iconFamily,
          lastActivityAt: lastActivity,
          hasBudget: true,
          initialOrder: seedIndexMap[b.budget.categoryId] ?? 999,
        ),
      );
    }

    // Add Categories (only if they don't have a specific budget)
    for (final c in expenseCats) {
      if (budgetCategoryIds.contains(c.id)) continue;

      final lastActivity = lastUsedCat[c.id] ?? DateTime(2000);
      items.add(
        UnifiedCategoryItem(
          id: 'cat_${c.id}',
          categoryId: c.id,
          nameKey: c.nameKey,
          iconCode: c.iconCode,
          iconFamily: c.iconFamily,
          lastActivityAt: lastActivity,
          hasBudget: false,
          initialOrder: seedIndexMap[c.id] ?? 999,
        ),
      );
    }

    // Sort strategy:
    // 1. Primary: Most recently used (lastActivityAt descending)
    // 2. Secondary: life-stage order (initialOrder ascending) for a stable first launch
    items.sort((a, b) {
      final activityCompare = b.lastActivityAt.compareTo(a.lastActivityAt);
      if (activityCompare != 0) return activityCompare;
      return a.initialOrder.compareTo(b.initialOrder);
    });

    unifiedItems.assignAll(items);

    // A rebuild can drop the resolved budget (e.g. the shared
    // BudgetLimitController had not loaded its list yet) while keeping the
    // selected category. Since the unified list represents a category that has
    // a budget with the budget item only, losing the budget leaves the selected
    // category with no visible card. Re-resolve it from the freshly built list.
    final currentCategory = selectedCategory.value;
    if (currentCategory != null && selectedBudget.value == null) {
      final budgetMatch = items.firstWhereOrNull(
        (i) => i.hasBudget && i.categoryId == currentCategory.id,
      );
      if (budgetMatch != null) {
        selectedBudget.value = _findBudgetById(budgetMatch.budgetId!);
      }
    }
    // Scroll to selected item after rebuild if it still exists
    final selectedStillExists =
        selectedBudgetStillExists || selectedCategoryStillExists;
    if (selectedStillExists) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected();
      });
    } else if (!selectedStillExists) {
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

  Future<void> _loadCategories() async {
    final result = await _getCategories();
    result.when((categories) {
      _cachedCategories.assignAll(categories);
    }, (error) {});
  }

  Future<void> _loadAll() async {
    hasLoadingCategories.value = true;
    hasLoadingUnified.value = true;

    try {
      await _loadCategories();
      await loadSuggestions();
      await _loadRecentExpenses();
      await _rebuildUnifiedItems();
    } catch (_) {
    } finally {
      hasLoadingCategories.value = false;
      hasLoadingUnified.value = false;
    }

    refreshTimeBasedSuggestion();

    if (hasEditing && editingTransaction != null) {
      _resolveCategoryForEdit(editingTransaction!);
    } else if (unifiedItems.isNotEmpty &&
        selectedBudget.value == null &&
        selectedCategory.value == null &&
        !hasEditing &&
        quickEntry.quickEntryController.text.isEmpty) {
      final first = unifiedItems.first;
      if (first.hasBudget) {
        final budget = _findBudgetById(first.budgetId!);
        if (budget != null) setBudget(budget);
      } else {
        final cat = getCachedCategoryById(first.categoryId);
        if (cat != null) setCategory(cat);
      }
    }
  }

  BudgetLimitEntity? _findBudgetById(String id) {
    return budgets.firstWhereOrNull((b) => b.budget.id == id)?.budget;
  }
}
