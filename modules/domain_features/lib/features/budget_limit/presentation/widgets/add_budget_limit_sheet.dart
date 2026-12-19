import 'package:cc_sdk/export_cc_sdk.dart' hide getIt;
import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/presentation/widgets/money_keypad_panel.dart';
import 'package:domain_features/core/presentation/widgets/prj_amount_input_section.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../../core/di/di.dart';
import '../../../guideline/export_guideline.dart';
import '../../domain/entities/budget_limit_entity.dart';
import '../get_x/add_budget_limit_sheet_controller.dart';
import 'budget_limit_category_selector.dart';
import 'budget_limit_estimate_suggestion.dart';
import 'budget_limit_lock_notice.dart';
import 'budget_limit_name_input.dart';

class AddBudgetLimitSheet extends GetView<AddBudgetLimitSheetController> {
  const AddBudgetLimitSheet({
    super.key,
    this.editTarget,
    this.hasFixedPriceInitially = false,
  });

  final BudgetLimitEntity? editTarget;

  /// Ticks "fixed cost" on a new limit, for the minimum-living step.
  final bool hasFixedPriceInitially;

  @override
  Widget build(BuildContext context) {
    return GetX<AddBudgetLimitSheetController>(
      init: getIt<AddBudgetLimitSheetController>()
        ..prepareForm(editTarget)
        ..hasFixedPrice.value =
            editTarget?.hasFixedPrice ?? hasFixedPriceInitially,
      dispose: (_) => Get.delete<AddBudgetLimitSheetController>(),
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
                    hasBottomInset: !controller.showKeypad.value,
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
                              context.respPadding(CcPaddingParams.SPACE_LG),
                            ),
                            child: _buildSheetContent(context, controller),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (controller.showKeypad.value)
                  MoneyKeypadPanel(
                    onKeyPress: controller.onKeyPress,
                    onDelete: controller.onDeleteKey,
                    onClear: () => controller.limitStr.value = '0',
                    suggestions: controller.quickAmounts,
                    onSuggestion: (value) =>
                        controller.limitStr.value = value.toString(),
                    onDone: controller.hideKeypad,
                    activeColor: context.expenseAccent,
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
    AddBudgetLimitSheetController controller,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!controller.hasEdit) ...[
          BudgetLimitCategorySelector(
            categories: controller.categories,
            selectedCategoryId: controller.selectedCategoryId.value,
            onCategorySelected: (cat) {
              FocusScope.of(context).unfocus();
              controller.onCategorySelected(cat);
            },
            onScrollControllerCreated: (c) =>
                controller.categoryScrollController = c,
          ),
          const CcSpaceXS(),
        ],
        BudgetLimitNameInput(
          controller: controller.nameController,
          errorText: controller.nameError.value,
          onClear: () => controller.nameController.clear(),
          onTap: () {
            if (controller.showKeypad.value) {
              controller.hideKeypad();
            }
          },
        ),
        const CcSpaceXS(),
        if (!controller.hasEdit && controller.estimatedLimit.value != null)
          BudgetLimitEstimateSuggestion(
            amount: controller.estimatedLimit.value ?? 0,
            onApply: controller.applyEstimate,
            onDismiss: controller.dismissEstimate,
          ),
        if (controller.limitLocked)
          BudgetLimitLockNotice(reason: controller.limitLockReason.value!)
        else
          Obx(
            () => PrjAmountInputSection(
              label: el.tr(PrjLocaleKeys.budget_limit),
              activeColor: context.expenseAccent,
              amountStr: controller.limitStr.value,
              quickAmounts: controller.quickAmounts,
              currencyCode: controller.currencyCode.value,
              hasKeypadVisible: controller.showKeypad.value,
              fieldKey: controller.amountFieldKey,
              onTap: () {
                controller.showKeypad.value = true;
                FocusScope.of(context).unfocus();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final ctx = controller.amountFieldKey.currentContext;
                  if (ctx != null) {
                    Scrollable.ensureVisible(
                      ctx,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  }
                });
              },
              onQuickAmountSelected: (amount) =>
                  controller.limitStr.value = amount.toString(),
              onClear: () => controller.limitStr.value = '0',
              onCopy: () =>
                  CcStringHelper.copyToClipboard(controller.limitStr.value),
            ),
          ),
        const CcSpaceSM(),
        Obx(
          () => CcSaveButton(
            onPressed: controller.hasValid
                ? () => controller.save(context)
                : null,
            label: el.tr(PrjLocaleKeys.common_save),
            hasLoading: controller.hasSubmitting.value,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AddBudgetLimitSheetController controller,
  ) {
    return CcSheetHeader(
      title: controller.hasEdit
          ? el.tr(PrjLocaleKeys.budget_edit_title)
          : el.tr(PrjLocaleKeys.budget_add_title),
      icon: Icons.pie_chart_rounded,
      compact: true,
      trailing: controller.limitLocked
          ? null
          : _buildFixedPriceHeaderToggle(context, controller),
    );
  }

  Widget _buildFixedPriceHeaderToggle(
    BuildContext context,
    AddBudgetLimitSheetController controller,
  ) {
    final scheme = context.ccColorScheme;
    final guideline = getIt<GuidelineProvider>();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CcBouncing(
          onTap: controller.toggleFixedPrice,
          borderRadius: context.brSm,
          child: Tooltip(
            message: el.tr(PrjLocaleKeys.budget_fixed_price),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.respDim(8),
                vertical: context.respDim(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Obx(
                    () => CcIconToken(
                      Icons.bolt_rounded,
                      size: 18,
                      color: controller.hasFixedPrice.value
                          ? scheme.primary
                          : scheme.outline,
                    ),
                  ),
                  Transform.scale(
                    scale: 0.7,
                    child: Obx(
                      () => CcCheckBox(
                        hasChecked: controller.hasFixedPrice.value,
                        onChanged: (_) => controller.toggleFixedPrice(),
                        checkedColor: scheme.primary,
                        uncheckedBorderColor: scheme.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Obx(() {
          guideline.bounceTrigger;
          if (!guideline.hasTaskActive('min_living')) {
            return const SizedBox.shrink();
          }
          return Positioned(
            top: context.respDim(-4),
            left: 0,
            child: PrjGuidelineBadge(
              size: context.respDim(4),
              label: guideline.bannerDescription,
              forceHideLabel: true,
              labelAbove: false,
              growRight: false,
            ),
          );
        }),
      ],
    );
  }
}
