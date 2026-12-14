import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/presentation/widgets/entry_additional_details_section.dart';
import 'package:domain_features/core/presentation/widgets/entry_submit_section.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../transaction/presentation/widgets/form_amount_section.dart';
import '../../../transaction/presentation/widgets/form_keypad_panel.dart';
import '../../../transaction/presentation/widgets/form_wallet_section.dart';
import '../../../transaction/presentation/widgets/transaction_submit_icon.dart';
import '../get_x/lend_form_controller.dart';
import '../get_x/liability_base_form_controller.dart';
import 'lend_asset_selector.dart';
import 'lend_direction_toggle.dart';
import 'outstanding_exceeded_hint.dart';

class LendForm extends StatefulWidget {
  const LendForm({super.key});

  @override
  State<LendForm> createState() => _LendFormState();
}

class _LendFormState extends State<LendForm> {
  late final LendFormController controller;
  final GlobalKey _amountFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    controller = Get.find<LendFormController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.loadSuggestions();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Pre-registered by TransactionController.onInit()
    return Obx(() {
      final hasIncrease =
          controller.action.value == LiabilityDirectionForm.increase;
      final accentColor = hasIncrease
          ? context.lendAccent
          : context.lendAccent.secondaryShade;

      return Column(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                FocusScope.of(context).unfocus();
                controller.hideKeypad();
              },
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                controller: controller.scrollController,
                child: CcFormTwoColumn.shouldUse(context)
                    ? _buildTwoColumnContent(context, controller, accentColor)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CcContentPadding(
                            child: LendDirectionToggle(
                              value: controller.action.value,
                              activeColor: accentColor,
                              onChanged: controller.setAction,
                            ),
                          ),
                          const CcSpaceSM(),
                          _buildInitiateSection(
                            context,
                            controller,
                            accentColor,
                          ),
                        ],
                      ),
              ),
            ),
          ),
          if (controller.showKeypad.value)
            _buildMoneyKeypadPanel(context, controller, accentColor),
        ],
      );
    });
  }

  /// Landscape tablet: direction toggle and lend selector on the left; amount,
  /// wallet and submit (with the "More details" ticket) on the right.
  Widget _buildTwoColumnContent(
    BuildContext context,
    LendFormController controller,
    Color accentColor,
  ) {
    return CcFormTwoColumn(
      leading: [
        LendDirectionToggle(
          value: controller.action.value,
          activeColor: accentColor,
          onChanged: controller.setAction,
        ),
        const CcSpaceSM(),
        LendAssetSelector(controller: controller, activeColor: accentColor),
      ],
      right: [
        Obx(() => _buildAmountSection(context, controller, accentColor)),
        Obx(
          () => OutstandingExceededHint(visible: controller.exceedsOutstanding),
        ),
        const CcSpaceSM(),
        Obx(() => _buildWalletSection(context, controller, accentColor)),
        const CcSpaceSM(),
        EntrySubmitSection(
          details: EntryAdditionalDetailsSection(
            date: controller.date,
            onDateSelected: controller.setDate,
            onCalendarTap: () => controller.pickDate(context),
            noteController: controller.noteController,
            activeColor: accentColor,
          ),
          submit: _buildSubmitButton(context, controller, accentColor),
        ),
        const CcSpaceXS(),
      ],
    );
  }

  Widget _buildInitiateSection(
    BuildContext context,
    LendFormController controller,
    Color accentColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LendAssetSelector(controller: controller, activeColor: accentColor),
        const CcSpaceSM(),
        CcFormCard(
          // On a flip phone cover the card and wallet carousel run to the
          // screen edge; the rest clears the status column.
          bleedCoverEnd: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(() => _buildAmountSection(context, controller, accentColor)),
              CcContentPadding(
                child: Obx(
                  () => OutstandingExceededHint(
                    visible: controller.exceedsOutstanding,
                  ),
                ),
              ),
              const CcSpaceSM(),
              Obx(() => _buildWalletSection(context, controller, accentColor)),
              const CcSpaceSM(),
              EntrySubmitSection(
                details: EntryAdditionalDetailsSection(
                  date: controller.date,
                  onDateSelected: controller.setDate,
                  onCalendarTap: () => controller.pickDate(context),
                  noteController: controller.noteController,
                  activeColor: accentColor,
                ),
                submit: _buildSubmitButton(context, controller, accentColor),
              ),
              const CcSpaceXS(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAmountSection(
    BuildContext context,
    LendFormController controller,
    Color accentColor,
  ) {
    final liability = controller.mergedItems
        .firstWhereOrNull(
          (b) => b.liability.id == controller.selectedLiabilityId.value,
        )
        ?.liability;

    final hasCollect =
        controller.action.value == LiabilityDirectionForm.decrease;

    final label =
        (hasCollect || (liability != null && liability.principalAmount > 0))
        ? el.tr(PrjLocaleKeys.transaction_amount)
        : el.tr(PrjLocaleKeys.transaction_liability_amount_lend_label);

    return FormAmountSection(
      controller: controller,
      label: label,
      activeColor: accentColor,
      fieldKey: _amountFieldKey,
    );
  }

  Widget _buildWalletSection(
    BuildContext context,
    LendFormController controller,
    Color accentColor,
  ) {
    final hasCollect =
        controller.action.value == LiabilityDirectionForm.decrease;
    final text = hasCollect
        ? el.tr(PrjLocaleKeys.transaction_source_debt)
        : el.tr(PrjLocaleKeys.transaction_liability_wallet_lend_label);

    return FormWalletSection(
      controller: controller,
      label: text,
      activeColor: accentColor,
    );
  }

  Widget _buildSubmitButton(
    BuildContext context,
    LendFormController controller,
    Color accentColor,
  ) {
    final hasCollect =
        controller.action.value == LiabilityDirectionForm.decrease;
    final liability = controller.mergedItems
        .firstWhereOrNull(
          (b) => b.liability.id == controller.selectedLiabilityId.value,
        )
        ?.liability;

    final String text;
    final bool isIncome;

    if (hasCollect) {
      text = el.tr(PrjLocaleKeys.transaction_record_collect);
      isIncome = true;
    } else {
      text = (liability != null && liability.principalAmount > 0)
          ? el.tr(PrjLocaleKeys.transaction_record_liability) // Lend more
          : el.tr(PrjLocaleKeys.transaction_liability_direction_lend);
      isIncome = false;
    }

    return CcSubmitButton(
      text: text,
      hasSubmitting: controller.hasSubmitting.value,
      hasEnabled: controller.canSubmit,
      onTap: () => controller.submitForm(context),
      activeColor: accentColor,
      leading: TransactionSubmitIcon(
        isIncome: isIncome,
        accentColor: accentColor,
      ),
    );
  }

  Widget _buildMoneyKeypadPanel(
    BuildContext context,
    LendFormController controller,
    Color accentColor,
  ) {
    return FormKeypadPanel(controller: controller, activeColor: accentColor);
  }
}
