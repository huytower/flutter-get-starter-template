import 'package:domain_features/features/category/export_category.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/unified_category_item.dart';
import '../widgets/base/category_selection_layout.dart';
import 'transaction_form_controller.dart';

/// Keeps the selected card of the income category picker in view, and the
/// widget keys the cards are measured with.
mixin IncomeCategoryScroll on TransactionFormController {
  RxList<UnifiedCategoryItem> get unifiedItems;
  Rx<CategoryEntity?> get selectedCategory;
  ScrollController get categoryScrollController;

  final Map<String, GlobalKey> _itemKeys = {};

  GlobalKey getItemKey(int index) {
    if (index < 0 || index >= unifiedItems.length) {
      return GlobalKey(debugLabel: 'income_item_invalid');
    }
    final itemId = unifiedItems[index].id;
    return _itemKeys.putIfAbsent(
      'income_$itemId',
      () => GlobalKey(debugLabel: 'income_item_$itemId'),
    );
  }

  int? _pendingScrollIndex;

  void scrollToSelected() {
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

  /// Drops the keys of cards that are no longer in [currentIds].
  void pruneItemKeys(Set<String> currentIds) =>
      _itemKeys.removeWhere((id, key) => !currentIds.contains(id));

  /// After the cards were rebuilt: scrolls to the selected one, or back to the
  /// start when the selection no longer exists.
  void scrollAfterRebuild({required bool selectedStillExists}) {
    if (selectedStillExists) {
      WidgetsBinding.instance.addPostFrameCallback((_) => scrollToSelected());
    } else {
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
