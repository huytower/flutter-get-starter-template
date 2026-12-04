import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/contracts/guideline_provider.dart';
import 'package:domain_features/core/di/di.dart';
import 'package:domain_features/core/domain/entities/liability_repayment_method.dart';
import 'package:domain_features/core/presentation/widgets/entry_additional_details_section.dart';
import 'package:domain_features/core/presentation/widgets/entry_submit_section.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../../guideline/presentation/widgets/prj_guideline_toggle_badge.dart';
import '../../../transaction/presentation/get_x/transaction_controller.dart';
import '../../../transaction/presentation/widgets/form_keypad_panel.dart';
import '../../../transaction/presentation/widgets/form_wallet_section.dart';
import '../get_x/borrow_form_controller.dart';
import '../get_x/liability_base_form_controller.dart';
import 'borrow_amount_section.dart';
import 'borrow_asset_selector.dart';
import 'borrow_direction_toggle.dart';
import 'borrow_submit_button.dart';
import 'liability_final_due_date_section.dart';
import 'liability_repayment_method_section.dart';
import 'outstanding_exceeded_hint.dart';

class BorrowForm extends StatefulWidget {
  const BorrowForm({super.key});

  @override
  State<BorrowForm> createState() => _BorrowFormState();
}

class _BorrowFormState extends State<BorrowForm> {
  late final BorrowFormController controller;
  final GlobalKey _amountFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    controller = Get.find<BorrowFormController>();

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
          ? context.borrowAccent
          : context.borrowAccent.secondaryShade;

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

  Widget _buildScrollableContent(
    BuildContext context,
    BorrowFormController controller,
    Color accentColor,
  ) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        controller.hideKeypad();
      },
      child: SingleChildScrollView(
        controller: controller.scrollController,
        child: CcFormTwoColumn.shouldUse(context)
            ? _buildTwoColumnContent(context, controller, accentColor)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CcContentPadding(
                    child: _buildBorrowDirectionToggle(
                      context,
                      controller,
                      accentColor,
                    ),
                  ),
                  const CcSpaceSM(),
                  _buildInitiateSection(context, controller, accentColor),
                ],
              ),
      ),
    );
  }

  /// Landscape tablet: direction toggle, liability selector and repayment
  /// method on the left; amount, wallet and submit (with the "More details"
  /// ticket) on the right.
  Widget _buildTwoColumnContent(
    BuildContext context,
    BorrowFormController controller,
    Color accentColor,
  ) {
    return CcFormTwoColumn(
      leading: [
        _buildBorrowDirectionToggle(context, controller, accentColor),
        const CcSpaceSM(),
        BorrowAssetSelector(controller: controller, activeColor: accentColor),
        // Repayment method + due date sit in the wide left column, between
        // the category and the bottom edge, so they never overflow.
        Padding(
          padding: EdgeInsets.only(
            left: context.respPadding(CcPaddingParams.PAGE_SM),
            top: context.respPadding(CcPaddingParams.SPACE_SM),
          ),
          child: _buildRepaymentMethodSection(controller, accentColor),
        ),
      ],
      right: [
        BorrowAmountSection(controller, accentColor, _amountFieldKey),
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
            extra: _buildDueDateDetails(controller, accentColor),
          ),
          submit: BorrowSubmitButton(controller, accentColor),
        ),
        const CcSpaceXS(),
      ],
    );
  }

  /// Final due date and reminder of a lump sum, in the "More details" sheet.
  Widget _buildDueDateDetails(
    BorrowFormController controller,
    Color accentColor,
  ) {
    return Obx(
      () =>
          controller.action.value == LiabilityDirectionForm.decrease ||
              controller.repaymentMethod.value !=
                  LiabilityRepaymentMethod.lumpSum
          ? const SizedBox.shrink()
          : LiabilityFinalDueDateSection(
              controller: controller,
              accentColor: accentColor,
            ),
    );
  }

  Widget _buildRepaymentMethodSection(
    BorrowFormController controller,
    Color accentColor,
  ) {
    return Obx(() {
      if (controller.action.value == LiabilityDirectionForm.decrease) {
        return const SizedBox.shrink();
      }
      return Column(
        children: [
          LiabilityRepaymentMethodSection(
            controller: controller,
            accentColor: accentColor,
          ),
          const CcSpaceSM(),
        ],
      );
    });
  }

  Widget _buildBorrowDirectionToggle(
    BuildContext context,
    BorrowFormController controller,
    Color accentColor,
  ) {
    final guideline = getIt<GuidelineProvider>().hasAvailable
        ? getIt<GuidelineProvider>()
        : null;

    return Stack(
      alignment: Alignment.topCenter,
      children: [
        BorrowDirectionToggle(
          value: controller.action.value,
          activeColor: accentColor,
          onChanged: controller.setAction,
        ),
        if (guideline != null)
          Obx(() {
            final txCtrl = Get.isRegistered<TransactionController>()
                ? Get.find<TransactionController>()
                : null;
            if (txCtrl == null ||
                !guideline.hasTaskActive('liability') ||
                txCtrl.selectedTabIndex.value !=
                    TransactionTabKind.borrow.index) {
              return const SizedBox.shrink();
            }
            return PrjGuidelineToggleBadge(label: guideline.bannerDescription);
          }),
      ],
    );
  }

  Widget _buildInitiateSection(
    BuildContext context,
    BorrowFormController controller,
    Color accentColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BorrowAssetSelector(controller: controller, activeColor: accentColor),
        const CcSpaceSM(),
        CcFormCard(
          // On a flip phone cover the card and wallet carousel run to the
          // screen edge; the rest clears the status column.
          bleedCoverEnd: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BorrowAmountSection(controller, accentColor, _amountFieldKey),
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
              CcContentPadding(
                child: _buildRepaymentMethodSection(controller, accentColor),
              ),
              EntrySubmitSection(
                details: EntryAdditionalDetailsSection(
                  date: controller.date,
                  onDateSelected: controller.setDate,
                  onCalendarTap: () => controller.pickDate(context),
                  noteController: controller.noteController,
                  activeColor: accentColor,
                  extra: _buildDueDateDetails(controller, accentColor),
                ),
                submit: BorrowSubmitButton(controller, accentColor),
              ),
              const CcSpaceXS(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWalletSection(
    BuildContext context,
    BorrowFormController controller,
    Color accentColor,
  ) {
    final hasRepay = controller.action.value == LiabilityDirectionForm.decrease;
    final text = hasRepay
        ? el.tr(PrjLocaleKeys.transaction_source_debt)
        : el.tr(PrjLocaleKeys.transaction_liability_wallet_borrow_label);

    return FormWalletSection(
      controller: controller,
      label: text,
      activeColor: accentColor,
    );
  }

  Widget _buildMoneyKeypadPanel(
    BuildContext context,
    BorrowFormController controller,
    Color accentColor,
  ) {
    return FormKeypadPanel(controller: controller, activeColor: accentColor);
  }
}
