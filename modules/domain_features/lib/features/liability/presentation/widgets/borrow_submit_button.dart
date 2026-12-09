import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../transaction/presentation/widgets/transaction_submit_icon.dart';
import '../get_x/borrow_form_controller.dart';
import '../get_x/liability_base_form_controller.dart';

/// The submit button of the borrow form: its text and icon follow the
/// direction (borrow or repay) and whether the debt already exists.
class BorrowSubmitButton extends StatelessWidget {
  const BorrowSubmitButton(this.controller, this.accentColor, {super.key});

  final BorrowFormController controller;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final hasRepay =
          controller.action.value == LiabilityDirectionForm.decrease;
      final liability = controller.mergedItems
          .firstWhereOrNull(
            (b) => b.liability.id == controller.selectedLiabilityId.value,
          )
          ?.liability;

      final String text;
      final bool isIncome;

      if (hasRepay) {
        text = el.tr(PrjLocaleKeys.transaction_record_repay);
        isIncome = false;
      } else {
        text = (liability != null && liability.principalAmount > 0)
            ? el.tr(PrjLocaleKeys.transaction_record_liability) // Borrow more
            : el.tr(
                PrjLocaleKeys.transaction_liability_direction_borrow,
              ); // Initiate
        isIncome = true;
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
    });
  }
}
