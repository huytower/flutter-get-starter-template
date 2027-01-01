import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/presentation/widgets/entry_additional_details_section.dart';
import 'package:domain_features/core/presentation/widgets/entry_submit_section.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../guideline/presentation/widgets/prj_guideline_toggle_badge.dart';
import '../../domain/entities/investment_direction.dart';
import '../get_x/investment_form_controller.dart';
import '../get_x/transaction_controller.dart';
import 'form_amount_section.dart';
import 'form_keypad_panel.dart';
import 'form_wallet_section.dart';
import 'investment_asset_selector.dart';
import 'investment_direction_toggle.dart';
import 'investment_new_item_section.dart';
import 'transaction_submit_icon.dart';

class InvestmentForm extends StatefulWidget {
  const InvestmentForm({super.key});

  @override
  State<InvestmentForm> createState() => _InvestmentFormState();
}

class _InvestmentFormState extends State<InvestmentForm> {
  late final InvestmentFormController controller;
  final GlobalKey _amountFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    controller = Get.find<InvestmentFormController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      controller.loadSuggestions();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final accentColor = _accentColor(context, controller.direction.value);

      return Column(
        children: [
          Expanded(
            child: _buildScrollableContent(context, controller, accentColor),
          ),
          if (controller.showKeypad.value)
            _buildMoneyKeypadPanel(context, controller, accentColor),
        ],
      );
    });
  }

  Color _accentColor(BuildContext context, InvestmentDirection direction) =>
      direction == InvestmentDirection.contribute
      ? context.investmentAccent
      : context.investmentAccent.secondaryShade;

  Widget _buildScrollableContent(
    BuildContext context,
    InvestmentFormController controller,
    Color accentColor,
  ) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        controller.hideKeypad();
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        controller: controller.scrollController,
        child: CcFormTwoColumn.shouldUse(context)
            ? _buildTwoColumnContent(context, controller, accentColor)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CcContentPadding(
                    child: buildInvestDirectionToggle(
                      context,
                      controller,
                      accentColor,
                    ),
                  ),
                  const CcSpaceSM(),
                  InvestmentAssetSelector(
                    controller: controller,
                    activeColor: accentColor,
                  ),
                  const CcSpaceSM(),
                  _buildFormFields(context, controller, accentColor),
                ],
              ),
      ),
    );
  }

  /// Landscape tablet: direction toggle and asset selector on the left;
  /// amount, wallet, new-item name and submit (with the "More details" ticket)
  /// on the right.
  Widget _buildTwoColumnContent(
    BuildContext context,
    InvestmentFormController controller,
    Color accentColor,
  ) {
    return CcFormTwoColumn(
      leading: [
        buildInvestDirectionToggle(context, controller, accentColor),
        const CcSpaceSM(),
        InvestmentAssetSelector(
          controller: controller,
          activeColor: accentColor,
        ),
      ],
      right: [
        _buildAmountSection(context, controller, accentColor),
        const CcSpaceSM(),
        Obx(() => _buildWalletSection(context, controller, accentColor)),
        const CcSpaceSM(),
        InvestmentNewItemSection(controller),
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

  Widget buildInvestDirectionToggle(
    BuildContext context,
    InvestmentFormController controller,
    Color accentColor,
  ) {
    final guideline = getIt<GuidelineProvider>();

    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Obx(
          () => InvestmentDirectionToggle(
            value: controller.direction.value,
            activeColor: accentColor,
            onChanged: controller.setDirection,
          ),
        ),
        Obx(() {
          final txCtrl = Get.find<TransactionController>();
          if (!guideline.hasTaskActive('investment') ||
              txCtrl.selectedTabIndex.value !=
                  TransactionTabKind.investment.index) {
            return const SizedBox.shrink();
          }
          return PrjGuidelineToggleBadge(label: guideline.bannerDescription);
        }),
      ],
    );
  }

  Widget _buildFormFields(
    BuildContext context,
    InvestmentFormController controller,
    Color accentColor,
  ) {
    return CcFormCard(
      // On a flip phone cover the card and wallet carousel run to the
      // screen edge; the rest clears the status column.
      bleedCoverEnd: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAmountSection(context, controller, accentColor),
          const CcSpaceSM(),
          Obx(() => _buildWalletSection(context, controller, accentColor)),
          const CcSpaceSM(),
          CcContentPadding(child: InvestmentNewItemSection(controller)),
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
    );
  }

  Widget _buildSubmitButton(
    BuildContext context,
    InvestmentFormController controller,
    Color accentColor,
  ) {
    return Obx(
      () => CcSubmitButton(
        text: el.tr(
          controller.direction.value == InvestmentDirection.contribute
              ? PrjLocaleKeys.transaction_record_investment
              : PrjLocaleKeys.transaction_record_investment_return,
        ),
        hasSubmitting: controller.hasSubmitting.value,
        hasEnabled: controller.canSubmit,
        onTap: () => controller.submitForm(context),
        activeColor: accentColor,
        gradient: context.investmentGoldGradient,
        gradientForegroundColor: context.ccColorScheme.onPrimary,
        leading: TransactionSubmitIcon(
          isIncome:
              controller.direction.value != InvestmentDirection.contribute,
          accentColor: accentColor,
        ),
      ),
    );
  }

  Widget _buildAmountSection(
    BuildContext context,
    InvestmentFormController controller,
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
    InvestmentFormController controller,
    Color accentColor,
  ) {
    final labelKey =
        controller.direction.value == InvestmentDirection.contribute
        ? PrjLocaleKeys.transaction_source_investment
        : PrjLocaleKeys.transaction_destination_investment;
    return FormWalletSection(
      controller: controller,
      label: el.tr(labelKey),
      activeColor: accentColor,
      background: context.investmentGoldCardGradient,
    );
  }

  Widget _buildMoneyKeypadPanel(
    BuildContext context,
    InvestmentFormController controller,
    Color accentColor,
  ) {
    return FormKeypadPanel(controller: controller, activeColor: accentColor);
  }
}
