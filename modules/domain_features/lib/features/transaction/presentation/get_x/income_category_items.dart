import 'package:domain_features/core/domain/entities/transaction_entity.dart';
import 'package:domain_features/features/category/export_category.dart';

import '../../../category/data/datasources/local/category_age_order.dart';
import '../models/unified_category_item.dart';

/// The cards of the income category picker, most recently used first.
class IncomeCategoryItems {
  const IncomeCategoryItems._();

  static List<UnifiedCategoryItem> build({
    required List<CategoryEntity> incomeCats,
    required List<TransactionEntity> recentIncomes,
    required Map<String, DateTime> lastRecordedCatTime,
    required int? birthYear,
  }) {
    // Map of CategoryID -> Last used Date
    final lastUsedCat = <String, DateTime>{};

    for (final tx in recentIncomes) {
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

    lastRecordedCatTime.forEach((catId, time) {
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
    final ageOrder = CategoryAgeOrder.incomeOrder(birthYear);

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

    return items;
  }
}
