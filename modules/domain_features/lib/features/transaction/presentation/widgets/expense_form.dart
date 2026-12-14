import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/entry_additional_details_section.dart';
import 'package:domain_features/core/presentation/widgets/entry_submit_section.dart';
import 'package:domain_features/export_domain_features.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../get_x/expense_form_controller.dart';
import 'expense_category_selection_section.dart';
import 'form_amount_section.dart';
import 'form_keypad_panel.dart';
import 'form_wallet_section.dart';
import 'transaction_submit_icon.dart';

class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key, this.tag});

  final String? tag;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  late final ExpenseFormController controller;
  final GlobalKey _amountFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    controller = widget.tag == null
        ? Get.find<ExpenseFormController>()
        : (Get.isRegistered<ExpenseFormController>(tag: widget.tag)
              ? Get.find<ExpenseFormController>(tag: widget.tag)
              : Get.put(getIt<ExpenseFormController>(), tag: widget.tag));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.loadSuggestions();
      controller.refreshTimeBasedSuggestion();
      if (widget.tag == null) controller.refreshLocationSuggestion();
    });
  }

  @override
  Widget build(BuildContext context) {
    final guideline = getIt<GuidelineProvider>();

    final accentColor = context.expenseAccent;

    return Column(
      children: [
        Expanded(
          child: _buildScrollableContent(
            context,
            controller,
            guideline,
            accentColor,
          ),
        ),
        Obx(
          () => controller.showKeypad.value
              ? _buildMoneyKeypadPanel(context, controller, accentColor)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildScrollableContent(
    BuildContext context,
    ExpenseFormController controller,
    GuidelineProvider guideline,
    Color accentColor,
  ) {
    return GestureDetector(
      // Tap on the body (outside the keypad) dismisses the keypad / keyboard.
      onTap: () {
        FocusScope.of(context).unfocus();
        controller.hideKeypad();
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        controller: controller.scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        child: CcFormTwoColumn.shouldUse(context)
            ? _buildTwoColumnContent(
                context,
                controller,
                guideline,
                accentColor,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExpenseCategorySelectionSection(
                    controller: controller,
                    activeColor: accentColor,
                  ),
                  const CcSpaceSM(),
                  Obx(
                    () => _buildFormFields(
                      context,
                      controller,
                      guideline,
                      accentColor,
                    ),
                  ),
                  const CcSpaceMD(),
                ],
              ),
      ),
    );
  }

  /// Left: category. Right: amount, source of expense and the submit row
  /// (with the "More details" ticket).
  Widget _buildTwoColumnContent(
    BuildContext context,
    ExpenseFormController controller,
    GuidelineProvider guideline,
    Color accentColor,
  ) {
    return Obx(
      () => CcFormTwoColumn(
        leading: [
          ExpenseCategorySelectionSection(
            controller: controller,
            activeColor: accentColor,
          ),
        ],
        right: [
          _buildAmountSection(context, controller, accentColor),
          if (!controller.hasEditing) ...[
            const CcSpaceSM(),
            _buildWalletSection(context, controller, accentColor),
          ],
          const CcSpaceSM(),
          EntrySubmitSection(
            hasTicket: !controller.hasEditing,
            details: controller.hasEditing
                ? CcContentPadding(
                    child: _buildDetailsSection(
                      context,
                      controller,
                      accentColor,
                    ),
                  )
                : _buildDetailsSection(context, controller, accentColor),
            submit: _buildSubmitButton(
              context,
              controller,
              guideline,
              accentColor,
            ),
          ),
          const CcSpaceXS(),
        ],
      ),
    );
  }

  /// Date + note ("More details" ticket, or inline note when editing).
  Widget _buildDetailsSection(
    BuildContext context,
    ExpenseFormController controller,
    Color accentColor,
  ) {
    if (controller.hasEditing) {
      return EntryAdditionalDetailsSection(
        hasInlineContent: true,
        date: controller.date,
        onDateSelected: controller.setDate,
        onCalendarTap: () => controller.pickDate(context),
        noteController: controller.noteController,
        activeColor: accentColor,
        hideDate: true,
      );
    }
    return EntryAdditionalDetailsSection(
      date: controller.date,
      onDateSelected: controller.setDate,
      onCalendarTap: () => controller.pickDate(context),
      noteController: controller.noteController,
      activeColor: accentColor,
    );
  }

  Widget _buildSubmitButton(
    BuildContext context,
    ExpenseFormController controller,
    GuidelineProvider guideline,
    Color accentColor,
  ) {
    return CcSubmitButton(
      text: controller.hasEditing
          ? el.tr(PrjLocaleKeys.common_save)
          : el.tr(PrjLocaleKeys.transaction_record_expense),
      hasSubmitting: controller.hasSubmitting.value,
      hasEnabled: controller.canSubmit,
      onTap: () => controller.submitForm(context),
      activeColor: accentColor,
      leading: TransactionSubmitIcon(isIncome: false, accentColor: accentColor),
      badge: guideline.hasTaskActive('first_transaction')
          ? PrjGuidelineBadge(
              size: context.respDim(6),
              label: guideline.bannerDescription,
              labelAbove: true,
              growRight: false,
            )
          : null,
    );
  }

  Widget _buildFormFields(
    BuildContext context,
    ExpenseFormController controller,
    GuidelineProvider guideline,
    Color accentColor,
  ) {
    return CcFormCard(
      // On a flip phone cover the card and the wallet carousel run to the
      // screen edge; the rest stays clear of the status column.
      bleedCoverEnd: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAmountSection(context, controller, accentColor),
          const CcSpaceSM(),
          if (!controller.hasEditing) ...[
            _buildWalletSection(context, controller, accentColor),
            const CcSpaceSM(),
          ],
          // The "More details" ticket tucks at the screen edge, over the
          // submit row on a flip phone cover; only the inline fields (editing)
          // need to clear the status column.
          EntrySubmitSection(
            hasTicket: !controller.hasEditing,
            details: controller.hasEditing
                ? CcContentPadding(
                    child: _buildDetailsSection(
                      context,
                      controller,
                      accentColor,
                    ),
                  )
                : _buildDetailsSection(context, controller, accentColor),
            submit: _buildSubmitButton(
              context,
              controller,
              guideline,
              accentColor,
            ),
          ),
          const CcSpaceXS(),
        ],
      ),
    );
  }

  Widget _buildAmountSection(
    BuildContext context,
    ExpenseFormController controller,
    Color accentColor,
  ) {
    return FormAmountSection(
      controller: controller,
      label: el.tr(PrjLocaleKeys.transaction_amount),
      activeColor: accentColor,
      fieldKey: _amountFieldKey,
    );
  }

  Widget _buildWalletSection(
    BuildContext context,
    ExpenseFormController controller,
    Color accentColor,
  ) {
    return FormWalletSection(
      controller: controller,
      label: el.tr(PrjLocaleKeys.transaction_source_expense),
      activeColor: accentColor,
    );
  }

  Widget _buildMoneyKeypadPanel(
    BuildContext context,
    ExpenseFormController controller,
    Color accentColor,
  ) {
    return FormKeypadPanel(controller: controller, activeColor: accentColor);
  }
}
