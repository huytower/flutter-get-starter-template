import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:collection/collection.dart';
import 'package:domain_features/features/category/export_category.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../../../core/presentation/widgets/category/category_pop_icons.dart';
import '../../../../core/presentation/widgets/category/prj_category_item.dart';
import '../get_x/category_selection_controller.dart';
import 'base/category_selection_layout.dart';

class CategorySelectionSection extends StatelessWidget {
  final Function(CategoryEntity)? onCategorySelected;

  /// The selection accent; null takes the scheme's primary.
  final Color? activeColor;

  /// Which categories to offer: [CategoryType.expense] or
  /// [CategoryType.income].
  final String type;

  /// When non-null, further restricts [type]'s categories to these
  /// `groupId`s — e.g. the Loan form passes only the Borrow or Lend
  /// `debt_loan` group depending on the selected direction. Null (the
  /// default) leaves every enabled category of [type] unfiltered.
  final List<String>? groupIds;

  /// When non-null, restricts selection to these specific category IDs.
  final List<String>? categoryIds;

  /// Pre-select (and report) the first category once loaded.
  final bool autoSelectFirst;

  /// Overrides the section title (defaults to the localized "Category"
  /// label) — e.g. the Loan form's Đi vay direction relabels this "Hình
  /// thức vay" since it's picking a loan type, not a spending category.
  final String? title;

  /// Pre-select this category id once loaded (e.g. editing a transaction
  /// that already has a category). Takes priority over [autoSelectFirst].
  final String? initialSelectedCategoryId;

  const CategorySelectionSection({
    super.key,
    this.onCategorySelected,
    this.activeColor,
    this.type = CategoryType.expense,
    this.groupIds,
    this.categoryIds,
    this.autoSelectFirst = false,
    this.title,
    this.initialSelectedCategoryId,
  });

  Color _activeColorOf(BuildContext context) =>
      activeColor ?? context.ccColorScheme.primary;

  @override
  Widget build(BuildContext context) {
    final tagSuffix = categoryIds != null ? '_filtered' : '';
    final tag =
        'category_selection_${type}_${groupIds?.join('_') ?? 'all'}$tagSuffix';

    // Create or find controller
    final controller = Get.isRegistered<CategorySelectionController>(tag: tag)
        ? Get.find<CategorySelectionController>(tag: tag)
        : Get.put(
            CategorySelectionController(getIt<GetCategoriesUseCase>()),
            tag: tag,
          );

    // Sync controller properties only if they changed
    final bool propertiesChanged =
        controller.type != type ||
        !const ListEquality().equals(controller.groupIds, groupIds) ||
        !const ListEquality().equals(controller.categoryIds, categoryIds) ||
        controller.autoSelectFirstEnabled != autoSelectFirst ||
        controller.initialId != initialSelectedCategoryId;

    if (propertiesChanged) {
      controller.type = type;
      controller.groupIds = groupIds;
      controller.categoryIds = categoryIds;
      controller.autoSelectFirstEnabled = autoSelectFirst;
      controller.initialId = initialSelectedCategoryId;
      controller.onSelected = onCategorySelected;

      // Only schedule refresh if properties actually changed to avoid loops
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<CategorySelectionController>(tag: tag)) {
          controller.refreshSelection(reload: true);
        }
      });
    }

    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(context),
          const CcSpaceXS(),
          controller.hasLoading.value
              ? const CcShimmerList()
              : _buildCategoryList(context, controller),
        ],
      );
    });
  }

  Widget _buildTitle(BuildContext context) {
    return CcSymmetricPadding(
      horizontal: CcPaddingParams.PAGE_SM,
      child: CcText(
        title ?? el.tr(PrjLocaleKeys.transaction_category),
        textStyle: context.ccTextTheme.labelMedium?.copyWith(
          color: context.ccColorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildCategoryList(
    BuildContext context,
    CategorySelectionController controller,
  ) {
    return CcHorizontalFadeScrollView(
      height: context.respDim(80),
      builder: (scrollController) => Obx(() {
        if (controller.pendingReveal) {
          controller.pendingReveal = false;
          final selectedId = controller.selectedCategoryId.value;
          final index = controller.categories.indexWhere(
            (c) => c.id == selectedId,
          );
          // Wait a frame so the list is attached, then bring the preselected
          // card into view (it may sit past the right edge, e.g. when editing).
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            CcScrollReveal.reveal(
              scrollController: scrollController,
              index: index,
              itemWidth: categoryItemWidth,
              itemGap: categoryItemGap,
              leadingPadding: CcPaddingParams.PAGE_SM,
              context: context,
              attemptsLeft: 6,
            );
          });
        }
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          controller: scrollController,
          padding: EdgeInsets.symmetric(
            horizontal: context.respPadding(CcPaddingParams.PAGE_SM),
          ),
          itemCount: controller.categories.length,
          separatorBuilder: (context, index) => const CcSpaceSM(),
          itemBuilder: (context, index) {
            final category = controller.categories[index];
            final hasSelected =
                controller.selectedCategoryId.value == category.id;
            return PrjCategoryItem(
              iconCode: category.iconCode,
              iconFamily: category.iconFamily,
              label: el.tr(category.nameKey),
              popIcon: CategoryPopIcons.of(category.nameKey),
              hasSelected: hasSelected,
              activeColor: _activeColorOf(context),
              onTap: () {
                controller.selectCategory(category);
                onCategorySelected?.call(category);
              },
            );
          },
        );
      }),
    );
  }
}
