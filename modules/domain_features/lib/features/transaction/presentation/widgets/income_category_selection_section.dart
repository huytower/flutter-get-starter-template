import 'package:domain_features/core/domain/entities/category_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/presentation/widgets/ticket/ticket_titled_content.dart';
import '../../../category/presentation/pages/category_settings_page.dart';
import '../get_x/income_form_controller.dart';
import 'base/category_selection_layout.dart';
import 'base/unified_category_item_widget.dart';

/// Specialized category selector for the Income tab.
///
/// Shows only standard income categories, sorted by most-recent activity.
/// Decoupled from the budget-limit logic used in the Expense tab.
class IncomeCategorySelectionSection extends StatelessWidget {
  const IncomeCategorySelectionSection({
    super.key,
    required this.controller,
    required this.activeColor,
  });

  final IncomeFormController controller;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.unifiedItems;
      final selectedCategory = controller.selectedCategory.value;

      final grid = CategorySelectionLayout(
        hasLoading: controller.hasLoadingUnified.value,
        items: items,
        scrollController: controller.categoryScrollController,
        onCustomize: () => CategorySettingsPage.open(
          context,
          initialSection: CategoryType.income,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          final hasSelected = selectedCategory?.id == item.categoryId;
          final key = ValueKey('income_${item.id}');

          return UnifiedCategoryItemWidget(
            key: key,
            item: item,
            hasSelected: hasSelected,
            activeColor: activeColor,
            onTap: () {
              final cat = controller.getCachedCategoryById(item.categoryId);
              if (cat != null) {
                controller.setCategory(cat);
              }
            },
          );
        },
      );

      return TicketTitledContent(
        title: el.tr(PrjLocaleKeys.transaction_category),
        child: grid,
      );
    });
  }
}
