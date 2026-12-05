import 'package:domain_features/core/domain/entities/liability_repayment_method.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/borrow_form_controller.dart';
import '../get_x/liability_direction_form.dart';
import 'liability_final_due_date_section.dart';
import 'liability_reminder_toggle.dart';

/// The repayment due date and reminder of a borrow, shown in the form's
/// "More details" sheet: the final due date and reminder of a lump sum, or the
/// per-period reminder of an installment plan. Nothing when repaying.
class BorrowDueDateDetails extends StatelessWidget {
  const BorrowDueDateDetails({
    super.key,
    required this.controller,
    required this.accentColor,
  });

  final BorrowFormController controller;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.action.value == LiabilityDirectionForm.decrease) {
        return const SizedBox.shrink();
      }
      if (controller.repaymentMethod.value ==
          LiabilityRepaymentMethod.lumpSum) {
        return LiabilityFinalDueDateSection(
          controller: controller,
          accentColor: accentColor,
        );
      }
      return LiabilityReminderToggle(
        controller: controller,
        accentColor: accentColor,
        label: el.tr(PrjLocaleKeys.transaction_liability_reminder_once_label),
      );
    });
  }
}
