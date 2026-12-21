import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/constant/currency_catalog.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../get_x/currency_selection_controller.dart';

part 'currency_selection_tiles.dart';
part 'currency_selection_footer.dart';

String getCurrencyFlag(String code) {
  switch (code.toUpperCase()) {
    case 'VND':
      return '🇻🇳';
    case 'USD':
      return '🇺🇸';
    case 'EUR':
      return '🇪🇺';
    case 'JPY':
      return '🇯🇵';
    case 'KRW':
      return '🇰🇷';
    case 'CNY':
      return '🇨🇳';
    default:
      return '🏳️';
  }
}

class CurrencySelectionContentSheet extends StatelessWidget {
  const CurrencySelectionContentSheet({
    super.key,
    required this.initialCurrencyCode,
    required this.controller,
  });

  final String initialCurrencyCode;
  final CurrencySelectionController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    // The actions sit in the body, so the frame has no action row.
    return CcPickerSheetFrame(
      title: el.tr(PrjLocaleKeys.profile_currency),
      icon: Icons.attach_money_rounded,
      body: Obx(() => _buildBody(context, scheme, controller)),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ColorScheme scheme,
    CurrencySelectionController controller,
  ) {
    final currencies = CurrencyConstants.supportedCurrencyCodes
        .where(
          (code) =>
              code.toUpperCase() !=
              controller.primaryCurrencyCode.value.toUpperCase(),
        )
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildCurrencyList(context, scheme, currencies, controller),
        if (_useGrid(context))
          ..._buildInlineFooter(context, scheme, controller)
        else ...[
          _buildDefaultCurrencyNotice(context, scheme, controller),
          _buildProviderAttribution(context, scheme),
          const CcSpaceXS(),
          _buildHiddenTagsSection(context, scheme, controller),
          _buildActions(context, scheme, controller),
        ],
        const CcSpaceXL(),
      ],
    );
  }

  // The sheet is capped narrower than the window, so the decision uses the
  // window class (small tablet and up, >= 600 dp), not the sheet's width.
  bool _useGrid(BuildContext context) =>
      context.windowSizeClass.hasAtLeast(CcWindowSizeClass.medium);
}
