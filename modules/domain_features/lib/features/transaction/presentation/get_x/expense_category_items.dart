import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/budget_limit/export_budget_limit.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:get/get.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../../../category/data/datasources/local/category_age_order.dart';
import '../models/unified_category_item.dart';

/// The cards of the expense category picker: each budget, then each category
/// without one, most recently used first.
class ExpenseCategoryItems {
  const ExpenseCategoryItems._();

  static List<UnifiedCategoryItem> build({
    required List<CategoryEntity> expenseCats,
    required List<BudgetLimitStatsEntity> budgets,
    required List<TransactionEntity> recentExpenses,
    required Map<String, DateTime> lastRecordedCatTime,
    required Map<String, DateTime> lastRecordedBudgetTime,
    required int? birthYear,
  }) {
    // Map of CategoryID -> Last used Date
    // Map of BudgetID -> Last used Date
    final lastUsedCat = <String, DateTime>{};
    final lastUsedBudget = <String, DateTime>{};

    for (final tx in recentExpenses) {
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

    lastRecordedCatTime.forEach((catId, time) {
      final current = lastUsedCat[catId];
      if (current == null || time.isAfter(current)) {
        lastUsedCat[catId] = time;
      }
    });
    lastRecordedBudgetTime.forEach((budgetId, time) {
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
    final ageOrder = CategoryAgeOrder.expenseOrder(birthYear);
    final seedIndexMap = <String, int>{};
    for (int i = 0; i < expenseCats.length; i++) {
      final ageIndex = ageOrder.indexOf(expenseCats[i].nameKey);
      seedIndexMap[expenseCats[i].id] = ageIndex >= 0
          ? ageIndex
          : ageOrder.length + i;
    }

    // Add Budgets (deduplicated by categoryId so each category appears at most ONCE)
    for (final b in budgets) {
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

    return items;
  }
}
