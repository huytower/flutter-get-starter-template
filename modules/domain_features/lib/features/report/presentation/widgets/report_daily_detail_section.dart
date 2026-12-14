import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../get_x/report_controller.dart';
import 'ai_advice_section.dart';
import 'report_daily_list.dart';

/// Daily-detail block of the report body: the edit-mode toggle row, the grouped
/// daily transaction list and the AI advice section below it. Hosted by
/// [ReportDailyDetailPage], whose app bar carries the page title.
class ReportDailyDetailSection extends StatelessWidget {
  const ReportDailyDetailSection({
    super.key,
    required this.controller,
    this.focusTransactionId,
  });

  final ReportController controller;
  final String? focusTransactionId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(
          () => ReportDailyList(
            transactions: controller.dailyListTransactions,
            includeInvestmentAndLiability:
                controller.userLevel.status.canUseInvestment ||
                controller.userLevel.status.canUseLiability,
            hasEditMode: controller.hasEditMode.value,
            focusTransactionId: focusTransactionId,
            reconciledUntil: controller.reconciledUntil.value,
          ),
        ),
        AiAdviceSection(controller: controller),
      ],
    );
  }
}
