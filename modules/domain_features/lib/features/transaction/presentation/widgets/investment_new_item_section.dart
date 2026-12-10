import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/budget/budget_name_helper.dart';
import '../get_x/investment_form_controller.dart';

/// The name field for a new investment item, shown only while one is being
/// added.
class InvestmentNewItemSection extends StatelessWidget {
  const InvestmentNewItemSection(this.controller, {super.key});

  final InvestmentFormController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.hasAddingNewItem.value) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildNameField(context), const CcSpaceSM()],
      );
    });
  }

  Widget _buildNameField(BuildContext context) {
    final selectedCat = controller.selectedCategory.value;
    final categoryNameKey = selectedCat?.nameKey ?? '';
    final categoryName = BudgetNameHelper.getDisplayName(
      name: el.tr(categoryNameKey),
      categoryNameKey: categoryNameKey.isNotEmpty ? categoryNameKey : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CcFormLabel(text: el.tr(PrjLocaleKeys.transaction_investment_item)),
        const CcSpaceXS(),
        TextField(
          controller: controller.newItemNameController,
          enabled: controller.quickEntry.hasVip.value,
          onChanged: controller.setNewItemName,
          style: context.ccTextTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: el.tr(PrjLocaleKeys.transaction_new_investment_item_hint),
            border: context.inputBorderTextField,
            contentPadding: EdgeInsets.symmetric(
              horizontal: context.respDim(12),
              vertical: context.respDim(10),
            ),
            suffixIcon: !controller.quickEntry.hasVip.value
                ? Tooltip(
                    message: el.tr(
                      PrjLocaleKeys.transaction_investment_item_vip_locked,
                      namedArgs: {'name': categoryName},
                    ),
                    child: CcPackIcon(
                      Icons.lock_outline,
                      size: 16,
                      color: context.ccColorScheme.outline,
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
