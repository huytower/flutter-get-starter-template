import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../transaction/presentation/widgets/form_amount_section.dart';
import '../get_x/borrow_form_controller.dart';
import '../get_x/liability_base_form_controller.dart';

/// The amount field of the borrow form; its label depends on whether the
/// borrowing is new, increased or repaid.
class BorrowAmountSection extends StatelessWidget {
  const BorrowAmountSection(
    this.controller,
    this.accentColor,
    this.fieldKey, {
    super.key,
  });

  final BorrowFormController controller;
  final Color accentColor;
  final GlobalKey fieldKey;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final liability = controller.mergedItems
          .firstWhereOrNull(
            (b) => b.liability.id == controller.selectedLiabilityId.value,
          )
          ?.liability;

      final hasRepay =
          controller.action.value == LiabilityDirectionForm.decrease;

      final label =
          (hasRepay || (liability != null && liability.principalAmount > 0))
          ? el.tr(PrjLocaleKeys.transaction_amount)
          : el.tr(PrjLocaleKeys.transaction_liability_amount_borrow_label);

      return FormAmountSection(
        controller: controller,
        label: label,
        activeColor: accentColor,
        fieldKey: fieldKey,
      );
    });
  }
}
