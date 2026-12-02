import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/report_controller.dart';
import 'financial_runway_widget.dart';

class ReportPageHeader extends StatelessWidget {
  const ReportPageHeader({
    super.key,
    required this.controller,
    required this.title,
    required this.onBackPressed,
    this.bottomReserve = 0,
  });

  final ReportController controller;
  final String title;
  final VoidCallback onBackPressed;

  /// Height at the bottom left empty, where the page's tab bar overlaps the
  /// header, so the runway banner ends above it.
  final double bottomReserve;

  @override
  Widget build(BuildContext context) {
    // Fill the parent height (already constrained by ReportPage). No hardcoded
    // base height — the header keeps a correct responsive ratio across screen
    // sizes via flex-based sections instead of a width-scaled respDim() magic
    // number. The Column children resolve against this bounded height.
    final hasDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = context.ccColorScheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (hasDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: scheme.background,
            systemNavigationBarIconBrightness: hasDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(context.respDim(16)),
            bottomRight: Radius.circular(context.respDim(16)),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            _buildHeroBackground(context),
            // Background full-bleed, foreground capped on wide windows.
            CcSideSafeArea(
              child: CcMaxWidth.content(child: _buildHeroForeground(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBackground(BuildContext context) {
    final hasDark = Theme.of(context).brightness == Brightness.dark;
    final assetPath = hasDark
        ? 'assets/bg/bg_header_dark.webp'
        : 'assets/bg/bg_header_light.webp';
    return Positioned.fill(child: Image.asset(assetPath, fit: BoxFit.cover));
  }

  Widget _buildHeroForeground(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (MediaQuery.of(context).padding.top > 0)
          SizedBox(height: MediaQuery.of(context).padding.top),

        // Using Spacers with flex factors to distribute space proportionally.
        const Spacer(flex: 1),
        _buildTitleRow(context),
        const Spacer(flex: 1),

        Flexible(
          flex: 20,
          child: CcSymmetricPadding(
            horizontal: CcPaddingParams.PAGE_XS,
            child: _buildRunwaySection(context),
          ),
        ),
        // Gives way first on a short window instead of overflowing.
        if (bottomReserve > 0)
          Flexible(flex: 6, child: SizedBox(height: bottomReserve)),
      ],
    );
  }

  Widget _buildTitleRow(BuildContext context) {
    return CcSymmetricPadding(
      horizontal: CcPaddingParams.PAGE_XS,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildBackButton(context),
          const CcSpaceXS(),
          Expanded(child: _buildPageTitle(context)),
          _buildFilterButton(context),
        ],
      ),
    );
  }

  /// Combined filter button for both wallet and transaction type.
  Widget _buildFilterButton(BuildContext context) {
    return Obx(() {
      final walletName = controller.filterWalletName.value;
      final type = controller.filterType.value;

      final hasWalletActive = walletName != null;
      final hasTypeActive = type != ReportFilterType.all;
      final hasActive = hasWalletActive || hasTypeActive;

      String label;
      if (hasWalletActive && hasTypeActive) {
        label = '$walletName · ${_typeLabel(type)}';
      } else if (hasWalletActive) {
        label = walletName;
      } else if (hasTypeActive) {
        label = _typeLabel(type);
      } else {
        label = el.tr(PrjLocaleKeys.report_filter_all_wallets);
      }

      final scheme = context.ccColorScheme;
      final hasDark = Theme.of(context).brightness == Brightness.dark;

      return Tooltip(
        message: el.tr(PrjLocaleKeys.report_filter_by_wallet),
        child: CcBouncing(
          borderRadius: BorderRadius.circular(context.respDim(8)),
          onTap: () => controller.openFilterPicker(context),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.respPadding(CcPaddingParams.SPACE_XS),
              vertical: context.respPadding(CcPaddingParams.SPACE_XS),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(context.respDim(16)),
                boxShadow: hasDark
                    ? null
                    : [
                        BoxShadow(
                          color: Theme.of(
                            context,
                          ).shadowColor.withValues(alpha: 0.10),
                          blurRadius: 20,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
                  vertical: context.respPadding(CcPaddingParams.SPACE_XS),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: context.respDim(100),
                      ),
                      child: CcText(
                        label,
                        align: Alignment.centerRight,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textStyle: context.ccTextTheme.labelMedium?.copyWith(
                          color: scheme.onPrimary,
                          fontWeight: hasActive
                              ? CcTypographyParams.bold
                              : CcTypographyParams.regular,
                        ),
                      ),
                    ),
                    const CcSpaceXS(),
                    Icon(
                      hasActive
                          ? Icons.filter_alt_rounded
                          : Icons.filter_alt_outlined,
                      color: scheme.onPrimary,
                      size: context.respIconSize(baseSize: 20),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  String _typeLabel(ReportFilterType type) {
    switch (type) {
      case ReportFilterType.all:
        return el.tr(PrjLocaleKeys.report_filter_all_types);
      case ReportFilterType.expense:
        return el.tr(PrjLocaleKeys.common_expense);
      case ReportFilterType.income:
        return el.tr(PrjLocaleKeys.common_income);
      case ReportFilterType.investment:
        return el.tr(PrjLocaleKeys.transaction_investment);
      case ReportFilterType.liability:
        return el.tr(PrjLocaleKeys.liability_title);
      case ReportFilterType.lend:
        return el.tr(PrjLocaleKeys.liability_lend);
    }
  }

  Widget _buildPageTitle(BuildContext context) {
    return CcText(
      title,
      textStyle: context.ccTextTheme.titleLarge?.copyWith(
        color: context.ccColorScheme.onPrimary,
        fontWeight: CcTypographyParams.bold,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildRunwaySection(BuildContext context) {
    return Obx(() {
      final runway = controller.runway.value;
      if (runway == null) return const SizedBox.shrink();

      // A short window (a flip phone's cover) leaves little room: drop the
      // line under the banner, and shrink rather than overflow.
      return LayoutBuilder(
        builder: (context, box) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: box.maxWidth,
            child: FinancialRunwayWidget(
              runway: runway,
              showChevron: false,
              hasDescription: box.maxHeight >= context.respDim(120),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildBackButton(BuildContext context) {
    return Obx(
      () => CcIconButton.bouncing(
        onTap: onBackPressed,
        icon: Icon(
          controller.hasEditMode.value
              ? Icons.close_rounded
              : Icons.arrow_back_ios_new_rounded,
          color: context.ccColorScheme.onPrimary,
          size: context.respIconSize(baseSize: 24),
        ),
      ),
    );
  }
}
