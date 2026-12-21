part of 'income_form_controller.dart';

extension _IncomeCategoryActions on IncomeFormController {
  Future<void> _rebuildUnifiedItems() async {
    // Track selected category before rebuild to preserve scroll position
    final selectedId = selectedCategory.value?.id;

    final result = await _getCategories();
    final allCats = result.tryGetSuccess() ?? [];
    final incomeCats = allCats
        .where((c) => c.type == CategoryType.income && c.hasEnabled)
        .toList();

    // Check if selected category still exists and is enabled
    final selectedCategoryStillExists = incomeCats.any(
      (c) => c.id == selectedId,
    );
    if (!selectedCategoryStillExists && selectedId != null) {
      // Clear selection if category no longer exists or is disabled
      selectedCategory.value = null;
    }

    // Clear old keys that are no longer in the new list
    final newIds = incomeCats.map((c) => 'cat_${c.id}').toSet();
    _itemKeys.removeWhere((id, key) => !newIds.contains(id));

    // Map of CategoryID -> Last used Date
    final lastUsedCat = <String, DateTime>{};

    for (final tx in _recentIncomes) {
      final txTime = DateTime.fromMicrosecondsSinceEpoch(
        int.tryParse(tx.id.split('_').first) ?? tx.date.microsecondsSinceEpoch,
      );
      if (tx.categoryId.isNotEmpty) {
        final current = lastUsedCat[tx.categoryId];
        if (current == null || txTime.isAfter(current)) {
          lastUsedCat[tx.categoryId] = txTime;
        }
      }
    }

    _lastRecordedCatTime.forEach((catId, time) {
      final current = lastUsedCat[catId];
      if (current == null || time.isAfter(current)) {
        lastUsedCat[catId] = time;
      }
    });

    final items = <UnifiedCategoryItem>[];

    // Tie-breaking order when lastActivityAt is the same (i.e. no history yet):
    // the life-stage order for the user's birth year, so a first-time user sees
    // the income sources people of their age actually have first (e.g. Allowance
    // for a student, Salary for a working adult). Categories not in that list
    // follow in seed order.
    final settings = await getIt<GetProfileSettingsUseCase>().call();
    final ageOrder = CategoryAgeOrder.incomeOrder(settings.birthYear);

    for (var i = 0; i < incomeCats.length; i++) {
      final c = incomeCats[i];
      final lastActivity = lastUsedCat[c.id] ?? DateTime(2000);
      final ageIndex = ageOrder.indexOf(c.nameKey);
      items.add(
        UnifiedCategoryItem(
          id: 'cat_${c.id}',
          categoryId: c.id,
          nameKey: c.nameKey,
          iconCode: c.iconCode,
          iconFamily: c.iconFamily,
          lastActivityAt: lastActivity,
          hasBudget: false,
          initialOrder: ageIndex >= 0 ? ageIndex : ageOrder.length + i,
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

    // Scroll to selected category after rebuild if it still exists
    if (selectedCategoryStillExists && selectedId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected();
      });
    } else if (!selectedCategoryStillExists) {
      // Reset scroll to start if selected category no longer exists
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

  void _scrollToSelected() {
    if (unifiedItems.isEmpty) return;
    if (!categoryScrollController.hasClients ||
        categoryScrollController.positions.isEmpty)
      return;

    final category = selectedCategory.value;
    if (category == null) return;

    final index = unifiedItems.indexWhere(
      (item) => item.categoryId == category.id,
    );
    if (index == -1) return;

    _pendingScrollIndex = index;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pendingScrollIndex == index) {
        revealCategoryGridItem(
          scrollController: categoryScrollController,
          index: index,
          itemCount: unifiedItems.length,
        );
      }
    });
  }

  void _resolveCategoryForEdit(TransactionEntity transaction) {
    if (transaction.categoryId.isNotEmpty) {
      final category = getCachedCategoryById(transaction.categoryId);
      if (category != null) {
        setCategory(category);
        return;
      }
    }
    clearCategorySelection();
  }

  Future<void> _loadCategories() async {
    final result = await _getCategories();
    result.when((categories) {
      _cachedCategories.assignAll(categories);
    }, (error) {});
  }
}
