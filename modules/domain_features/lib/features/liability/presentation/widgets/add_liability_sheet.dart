import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/domain/entities/liability_entity.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/di/di.dart';
import '../../../../core/presentation/helper/name_suggestions.dart';
import '../../../../core/presentation/widgets/category/category_pop_icons.dart';
import '../../../../core/presentation/widgets/category/prj_category_item.dart';
import '../../../../core/presentation/widgets/prj_suggested_name_field.dart';
import '../get_x/add_liability_sheet_controller.dart';
import '../helper/liability_name_suggestions.dart';
import 'liability_direction_picker.dart';
import 'liability_name_readout.dart';

class AddLiabilitySheet extends GetView<AddLiabilitySheetController> {
  const AddLiabilitySheet({
    super.key,
    this.initialDirection = LiabilityDirection.borrow,
    this.showDirectionToggle = false,
    this.editing,
  });

  final String initialDirection;
  final bool showDirectionToggle;

  /// Changes the type and icon of this liability instead of adding one.
  final LiabilityEntity? editing;

  static Future<bool?> show(
    BuildContext context, {
    String initialDirection = LiabilityDirection.borrow,
    bool showDirectionToggle = false,
    LiabilityEntity? editing,
  }) {
    return CcAdaptiveBottomSheet.show<bool>(
      context: context,
      builder: (_) => AddLiabilitySheet(
        initialDirection: initialDirection,
        showDirectionToggle: showDirectionToggle,
        editing: editing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AddLiabilitySheetController>(
      init: getIt<AddLiabilitySheetController>()
        ..prepareForm(
          initialDirection: initialDirection,
          showDirectionToggle: showDirectionToggle,
          editing: editing,
        ),
      dispose: (_) => Get.delete<AddLiabilitySheetController>(),
      builder: (controller) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Shrinks and scrolls when the window is short (landscape), so
                // the rest of the sheet (e.g. the keypad) always fits.
                Flexible(
                  child: CcSheetCard(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildHeader(context, controller),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              context.respPadding(CcPaddingParams.SPACE_LG),
                              0,
                              context.respPadding(CcPaddingParams.SPACE_LG),
                              context.respPadding(CcPaddingParams.SPACE_MD),
                            ),
                            child: _buildSheetContent(context, controller),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetContent(
    BuildContext context,
    AddLiabilitySheetController controller,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.showDirectionToggle.value) ...[
          LiabilityDirectionPicker(
            value: controller.direction,
            onChanged: controller.setDirection,
          ),
          const CcSpaceMD(),
        ],
        _buildLiabilityCategoryPicker(context, controller),
        const CcSpaceMD(),
        _buildNameField(controller),
        const CcSpaceMD(),
        _buildSaveButton(context, controller),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AddLiabilitySheetController controller,
  ) {
    return Obx(() {
      final titleKey = controller.editing.value != null
          ? PrjLocaleKeys.common_edit
          : controller.direction.value == LiabilityDirection.lend
          ? PrjLocaleKeys.transaction_liability_direction_lend
          : PrjLocaleKeys.transaction_record_debt;

      return CcSheetHeader(
        title: el.tr(titleKey),
        icon: Icons.handshake_rounded,
        compact: true,
      );
    });
  }

  Widget _buildLiabilityCategoryPicker(
    BuildContext context,
    AddLiabilitySheetController controller,
  ) {
    return Obx(() {
      final categories = controller.liabilityCategories.toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CcText(
            el.tr(PrjLocaleKeys.transaction_category),
            textStyle: context.ccTextTheme.labelMedium?.copyWith(
              color: context.ccColorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
          const CcSpaceSM(),
          CcHorizontalFadeScrollView(
            height: context.respDim(80),
            builder: (scrollController) => ListView.separated(
              scrollDirection: Axis.horizontal,
              controller: scrollController,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const CcSpaceSM(),
              itemBuilder: (context, index) {
                final category = categories[index];
                return Obx(() {
                  final hasSelected =
                      controller.selectedLiabilityCategory.value?.id ==
                      category.id;
                  return PrjCategoryItem(
                    iconCode: category.iconCode,
                    iconFamily: category.iconFamily,
                    label: el.tr(category.nameKey),
                    popIcon: CategoryPopIcons.of(category.nameKey),
                    hasSelected: hasSelected,
                    onTap: () => controller.selectLiabilityCategory(category),
                  );
                });
              },
            ),
          ),
        ],
      );
    });
  }

  Widget _buildNameField(AddLiabilitySheetController controller) {
    final target = controller.editing.value;
    if (target != null) {
      return LiabilityNameReadout(
        label: el.tr(PrjLocaleKeys.transaction_liability_name_label),
        name: target.categoryLabel,
      );
    }
    return Obx(
      () => PrjSuggestedNameField(
        controller: controller.nameController,
        labelText: el.tr(PrjLocaleKeys.transaction_liability_name_label),
        maxLength: 25,
        suggestions: NameSuggestions.fromKey(
          LiabilityNameSuggestions.keyFor(
            controller.selectedLiabilityCategory.value?.id,
          ),
        ),
        errorText: controller.nameError.value,
        // Keeps the category (and its suggestions) so the user can pick one.
        onClear: () => controller.nameError.value = null,
      ),
    );
  }

  Widget _buildSaveButton(
    BuildContext context,
    AddLiabilitySheetController controller,
  ) {
    return Obx(() {
      final bool canSave =
          controller.selectedLiabilityCategory.value != null &&
          controller.hasNameValid.value &&
          !controller.hasSubmitting.value;

      return CcSaveButton(
        onPressed: canSave ? () => controller.save(context) : null,
        label: el.tr(PrjLocaleKeys.common_save),
        hasLoading: controller.hasSubmitting.value,
      );
    });
  }
}
