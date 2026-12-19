part of 'add_liquid_sheet.dart';

extension _LiquidWalletTypeOptions on AddLiquidSheet {
  Widget _buildTypeSelector(
    BuildContext context,
    AddLiquidSheetController controller,
  ) {
    // Read selection before the lazy list builds so GetX observes it.
    final selectedType = controller.newType.value;
    final options = [
      (WalletType.bank, el.tr(PrjLocaleKeys.wallet_bank)),
      (WalletType.ewallet, el.tr(PrjLocaleKeys.wallet_ewallet)),
      if (controller.hasEmergencyFundOffered)
        (WalletType.emergencyFund, el.tr(PrjLocaleKeys.wallet_emergency_fund)),
    ];
    final shadows = context.themedShadow(
      CcSurfaceTheme.of(context).softShadow.copyWith(opacity: 0.3),
      color: context.ccColorScheme.shadow,
    );
    final labelStyle = context.ccTextTheme.labelSmall;
    final labelHeight =
        MediaQuery.textScalerOf(
          context,
        ).scale(labelStyle?.fontSize ?? context.respFontSize(12)) *
        (labelStyle?.height ?? 1.4);
    final height = (context.respDim(51) + labelHeight * 2).clamp(
      context.respDim(80),
      double.infinity,
    );
    return CcHorizontalFadeScrollView(
      height: height,
      builder: (scrollController) => ListView.separated(
        scrollDirection: Axis.horizontal,
        controller: scrollController,
        itemCount: options.length,
        separatorBuilder: (_, _) => const CcSpaceSM(),
        itemBuilder: (context, index) {
          final (type, label) = options[index];
          return PrjCategoryItem(
            iconCode: walletIconFor(type).codePoint,
            popIcon: WalletPopIcons.of(type),
            label: label,
            hasSelected: selectedType == type,
            contentShadows: shadows,
            onTap: () => controller.selectType(type),
          );
        },
      ),
    );
  }
}
