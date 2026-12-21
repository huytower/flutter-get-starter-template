part of 'currency_selection_content_sheet.dart';

extension _CurrencySelectionTiles on CurrencySelectionContentSheet {
  Widget _buildHiddenTagsSection(
    BuildContext context,
    ColorScheme scheme,
    CurrencySelectionController controller,
  ) {
    if (!controller.showHiddenTags.value) return const SizedBox.shrink();

    final currencies = CurrencyConstants.supportedCurrencyCodes
        .where(
          (code) =>
              code.toUpperCase() !=
              controller.primaryCurrencyCode.value.toUpperCase(),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        context.respPadding(CcPaddingParams.PAGE_MD),
        0,
        context.respPadding(CcPaddingParams.PAGE_MD),
        context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      child: Wrap(
        spacing: context.respDim(8),
        runSpacing: context.respDim(8),
        children: currencies.map((code) {
          final hasSelected =
              code.toUpperCase() ==
              controller.primaryCurrencyCode.value.toUpperCase();
          final symbol = MoneyFormatter.getSymbol(code);
          return InkWell(
            onTap: controller.canSelectCurrency(code)
                ? () {
                    controller.setPrimaryCurrency(code);
                  }
                : null,
            borderRadius: context.brMd,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.respDim(10),
                vertical: context.respDim(6),
              ),
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border.all(
                  color: hasSelected
                      ? scheme.primary
                      : scheme.outline.withValues(alpha: 0.3),
                  width: hasSelected ? 1.5 : 1,
                ),
                borderRadius: context.brMd,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CcPackCheckbox(
                      value: hasSelected,
                      onChanged: controller.canSelectCurrency(code)
                          ? (_) {
                              controller.setPrimaryCurrency(code);
                            }
                          : null,
                      activeColor: scheme.primary,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const SizedBox(width: 6),
                  CcText(
                    symbol,
                    textStyle: context.ccTextTheme.bodySmall?.copyWith(
                      fontWeight: context.ccTextTheme.labelLarge?.fontWeight,
                      color: hasSelected ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 4),
                  CcText(
                    code,
                    textStyle: context.ccTextTheme.bodySmall?.copyWith(
                      fontWeight: hasSelected
                          ? context.ccTextTheme.labelLarge?.fontWeight
                          : context.ccTextTheme.bodySmall?.fontWeight,
                      color: hasSelected ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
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
        onTap: controller.canSelectCurrency(code)
            ? () => controller.setPrimaryCurrency(code)
            : null,
      ),
    );
  }
}
