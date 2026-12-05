import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/liability_base_form_controller.dart';
import 'liability_date_row.dart';
import 'liability_reminder_toggle.dart';

/// The final due date of a lump sum, then its reminder on a row of its own.
class LiabilityFinalDueDateSection extends StatelessWidget {
  final LiabilityBaseFormController controller;
  final Color accentColor;

  const LiabilityFinalDueDateSection({
    super.key,
    required this.controller,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDueDateRow(context),
        const CcSpaceSM(),
        LiabilityReminderToggle(
          controller: controller,
          accentColor: accentColor,
          label: el.tr(PrjLocaleKeys.transaction_liability_reminder_once_label),
        ),
      ],
    );
  }

  Widget _buildDueDateRow(BuildContext context) {
    return Row(
      children: [
        CcFormLabel(
          text: el.tr(PrjLocaleKeys.transaction_liability_final_due_date_label),
        ),
        const CcSpaceSM(),
        Expanded(
          child: CcBouncing(
            onTap: () => controller.pickFinalDueDate(context),
            borderRadius: context.brMd,
            child: Container(
              height: context.respDim(40),
              padding: EdgeInsets.symmetric(
                horizontal: context.respPadding(CcPaddingParams.SPACE_XS),
              ),
              decoration: BoxDecoration(
                color: context.ccColorScheme.surfaceVariant.withAlpha(80),
                borderRadius: context.brMd,
                border: Border.all(
                  color: context.ccColorScheme.outlineVariant.withAlpha(10),
                  width: 0.4,
                ),
              ),
              child: Obx(
                () => LiabilityDateRow(
                  date: controller.finalDueDate.value,
                  icon: Icons.event_outlined,
                  iconSize: 18,
                  iconColor: accentColor,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
