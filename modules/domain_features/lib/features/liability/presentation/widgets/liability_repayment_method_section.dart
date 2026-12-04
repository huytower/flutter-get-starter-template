import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/features/liability/export_liability.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/liability_base_form_controller.dart';

class LiabilityRepaymentMethodSection extends StatelessWidget {
  final LiabilityBaseFormController controller;
  final Color accentColor;

  const LiabilityRepaymentMethodSection({
    super.key,
    required this.controller,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final hasBorrowSide = controller.direction == LiabilityDirection.borrow;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMethodRow(
            context,
            label: CcFormLabel(
              text: hasBorrowSide
                  ? el.tr(
                      PrjLocaleKeys
                          .transaction_liability_repayment_method_label,
                    )
                  : el.tr(
                      PrjLocaleKeys
                          .transaction_liability_collection_method_label,
                    ),
            ),
            toggle: (width) => LiabilityPillToggle(
              width: width,
              selectedIndex:
                  controller.repaymentMethod.value ==
                      LiabilityRepaymentMethod.installment
                  ? 0
                  : 1,
              firstLabel: hasBorrowSide
                  ? el.tr(
                      PrjLocaleKeys.transaction_liability_method_installment,
                    )
                  : el.tr(
                      PrjLocaleKeys
                          .transaction_liability_method_installment_lend,
                    ),
              secondLabel: hasBorrowSide
                  ? el.tr(PrjLocaleKeys.transaction_liability_method_lump_sum)
                  : el.tr(
                      PrjLocaleKeys.transaction_liability_method_lump_sum_lend,
                    ),
              activeColor: accentColor,
              onChanged: (index) => controller.setRepaymentMethod(
                index == 0
                    ? LiabilityRepaymentMethod.installment
                    : LiabilityRepaymentMethod.lumpSum,
              ),
            ),
          ),
          // The due date of a lump sum is in the form's "More details" sheet.
          if (controller.repaymentMethod.value ==
              LiabilityRepaymentMethod.installment) ...[
            const CcSpaceSM(),
            LiabilityInstallmentScheduleSection(
              controller: controller,
              accentColor: accentColor,
            ),
          ],
        ],
      );
    });
  }

  /// Label and toggle on one line; on a small (~7") tablet held sideways the
  /// column is too narrow for both, so the toggle drops to its own line and
  /// spans the column. Phones and larger tablets keep the single line.
  Widget _buildMethodRow(
    BuildContext context, {
    required Widget label,
    required Widget Function(double width) toggle,
  }) {
    // Too narrow for both (a small tablet, a flip phone cover): stack them.
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasRoom =
            !CcTwoColumn.hasSmallTablet(context) &&
            constraints.maxWidth >= context.respDim(300);
        if (hasRoom) {
          return Row(
            children: [label, const Spacer(), toggle(context.respDim(220))],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [label, const CcSpaceSM(), toggle(double.infinity)],
        );
      },
    );
  }
}
