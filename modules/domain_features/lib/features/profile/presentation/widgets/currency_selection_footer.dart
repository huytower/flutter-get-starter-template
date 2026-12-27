part of 'currency_selection_content_sheet.dart';

extension _CurrencySelectionFooter on CurrencySelectionContentSheet {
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
                  _buildDefaultCurrencyNotice(
                    context,
                    scheme,
                    controller,
                    inline: true,
                  ),
                  _buildProviderAttribution(context, scheme, inline: true),
                ],
              ),
            ),
            ..._buildActionButtons(context, scheme, controller),
          ],
        ),
      ),
      _buildHiddenTagsSection(context, scheme, controller),
    ];
  }

  Widget _buildDefaultCurrencyNotice(
    BuildContext context,
    ColorScheme scheme,
    CurrencySelectionController controller, {
    bool inline = false,
  }) {
    if (controller.hasDisplayOnly) {
      return Padding(
        padding: EdgeInsets.all(context.respDim(CcPaddingParams.SPACE_MD)),
        child: Text(
          el.tr(PrjLocaleKeys.financial_commands_currency_locked),
          style: context.ccTextTheme.bodySmall,
        ),
      );
    }
    return Padding(
      padding: inline
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(
              horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
              vertical: context.respPadding(CcPaddingParams.SPACE_XS),
            ),
      child: Row(
        mainAxisAlignment: inline
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          RichText(
            text: TextSpan(
              text: el.tr(
                PrjLocaleKeys.financial_commands_primary,
                namedArgs: {'code': controller.primaryCurrencyCode.value},
              ),
              style: context.ccTextTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.7),
              ),
              children: [
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () => controller.toggleHiddenTags(),
                    child: Text(
                      el.tr(PrjLocaleKeys.financial_commands_change),
                      style: context.ccTextTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderAttribution(
    BuildContext context,
    ColorScheme scheme, {
    bool inline = false,
  }) {
    return CcText(
      el.tr(PrjLocaleKeys.profile_currency_rate_provider),
      align: inline ? Alignment.centerLeft : Alignment.center,
      textAlign: inline ? TextAlign.start : TextAlign.center,
      textStyle: context.ccTextTheme.labelSmall?.copyWith(
        color: scheme.onSurface.withValues(alpha: 0.5),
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
            fontWeight: context.ccTextTheme.labelLarge?.fontWeight,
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
            fontWeight: context.ccTextTheme.labelLarge?.fontWeight,
          ),
        ),
      ),
    ];
  }
}
