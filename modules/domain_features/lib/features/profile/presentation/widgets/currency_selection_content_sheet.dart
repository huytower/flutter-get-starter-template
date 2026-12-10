import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/constant/currency_catalog.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/constant/currency_constants.dart';
import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../get_x/currency_selection_controller.dart';
import 'currency_default_notice.dart';
import 'currency_hidden_tags_section.dart';
import 'currency_provider_attribution.dart';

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
  });

  final String initialCurrencyCode;

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<CurrencySelectionController>()
        ? Get.find<CurrencySelectionController>()
        : Get.put(getIt<CurrencySelectionController>());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.hasInitialized) {
        controller.loadInitialCurrency(initialCurrencyCode);
      }
    });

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
          CurrencyDefaultNotice(controller: controller),
          const CurrencyProviderAttribution(),
          const CcSpaceXS(),
          CurrencyHiddenTagsSection(controller: controller),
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

  /// Tablet footer: the notice + attribution share one row with the actions.
  List<Widget> _buildInlineFooter(
    BuildContext context,
    ColorScheme scheme,
    CurrencySelectionController controller,
  ) {
    return [
      Padding(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
          vertical: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CurrencyDefaultNotice(controller: controller, inline: true),
                  const CurrencyProviderAttribution(inline: true),
                ],
              ),
            ),
            ..._buildActionButtons(context, scheme, controller),
          ],
        ),
      ),
      CurrencyHiddenTagsSection(controller: controller),
    ];
  }

  Widget _buildCurrencyList(
    BuildContext context,
    ColorScheme scheme,
    List<String> currencies,
    CurrencySelectionController controller,
  ) {
    return CcSymmetricPadding(
      horizontal: CcPaddingParams.PAGE_MD,
      vertical: CcPaddingParams.SPACE_SM,
      child: _buildTiles(context, scheme, currencies, controller),
    );
  }

  Widget _buildTiles(
    BuildContext context,
    ColorScheme scheme,
    List<String> currencies,
    CurrencySelectionController controller,
  ) {
    final tiles = [
      for (final code in currencies)
        _buildCurrencyTile(context, code, controller),
    ];
    if (!_useGrid(context)) return Column(children: tiles);
    return CcMultiColumn(
      columns: 2,
      columnGap: context.respDim(8),
      children: tiles,
    );
  }

  Widget _buildCurrencyTile(
    BuildContext context,
    String code,
    CurrencySelectionController controller,
  ) {
    final definition = CurrencyCatalog.getDefinition(code);

    final hasSelected =
        code.toUpperCase() ==
        controller.primaryCurrencyCode.value.toUpperCase();
    final hasLoading = controller.loadingRateByCurrency[code] ?? false;
    final convertedAmount = controller.convertedAmounts[code];
    final String displayAmount;

    final baseCurrency = controller.primaryCurrencyCode.value;
    final bool hasBaseVnd = baseCurrency.toUpperCase() == 'VND';
    final formatCurrencyCode = hasBaseVnd ? baseCurrency : code;

    if (hasLoading && convertedAmount == null) {
      displayAmount = '...';
    } else if (convertedAmount != null) {
      displayAmount = MoneyFormatter.formatWithSymbol(
        convertedAmount,
        currencyCode: formatCurrencyCode,
      );
    } else {
      displayAmount = 'N/A';
    }

    return Padding(
      padding: EdgeInsets.only(bottom: context.respDim(8)),
      child: CcOptionTile(
        leading: Text(getCurrencyFlag(code)),
        overline: code,
        title: el.tr(definition.nameKey),
        trailingText: displayAmount,
        trailingColor: context.ccStatusColors.success,
        hasSelected: hasSelected,
        onTap: () => controller.setPrimaryCurrency(code),
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    ColorScheme scheme,
    CurrencySelectionController controller,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
        vertical: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: _buildActionButtons(context, scheme, controller),
      ),
    );
  }

  List<Widget> _buildActionButtons(
    BuildContext context,
    ColorScheme scheme,
    CurrencySelectionController controller,
  ) {
    return [
      TextButton(
        onPressed: () {
          Navigator.of(context).pop(null);
        },
        child: CcText(
          el.tr(PrjLocaleKeys.common_cancel),
          textStyle: context.ccTextTheme.titleMedium?.copyWith(
            color: scheme.primary,
            fontWeight: CcTypographyParams.semiBold,
          ),
        ),
      ),
      const CcSpaceSM(),
      TextButton(
        onPressed: () {
          final selectedCode = controller.primaryCurrencyCode.value;
          Navigator.of(context).pop(selectedCode);
        },
        child: CcText(
          el.tr(PrjLocaleKeys.common_ok),
          textStyle: context.ccTextTheme.titleMedium?.copyWith(
            color: scheme.primary,
            fontWeight: CcTypographyParams.semiBold,
          ),
        ),
      ),
    ];
  }
}
