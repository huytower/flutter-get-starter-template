import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:flutter/material.dart';

import '../get_x/currency_selection_controller.dart';
import 'currency_selection_content_sheet.dart';

class CurrencySelectionSheet extends StatelessWidget {
  const CurrencySelectionSheet({
    super.key,
    required this.initialCurrencyCode,
    required this.controller,
  });

  final String initialCurrencyCode;
  final CurrencySelectionController controller;

  static Future<String?> show(
    BuildContext context,
    String initialCurrencyCode,
    CurrencySelectionController controller, {
    bool displayOnly = false,
  }) {
    controller.beginSelection(initialCurrencyCode, displayOnly: displayOnly);
    return CcAdaptiveBottomSheet.show<String>(
      context: context,
      // Two columns of tiles need more room than a plain list sheet.
      tabletMaxWidth: 840,
      builder: (context) => CurrencySelectionSheet(
        initialCurrencyCode: initialCurrencyCode,
        controller: controller,
      ),
    ).whenComplete(controller.endSelection);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(
        context,
      ).copyWith(scaffoldBackgroundColor: Colors.transparent),
      child: CurrencySelectionContentSheet(
        initialCurrencyCode: initialCurrencyCode,
        controller: controller,
      ),
    );
  }
}
