import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import '../../domain/report_range.dart';
import '../get_x/report_controller.dart';

class ReportTabBar extends StatelessWidget {
  const ReportTabBar({super.key, required this.controller});

  final ReportController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ccColorScheme;

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.PAGE_MD),
      ),
      height: context.respDim(40),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: context.brXl,
        boxShadow: context.raisedShadow,
      ),
      padding: EdgeInsets.all(context.respDim(CcPaddingParams.SPACE_XS)),
      child: _buildActualTabBar(context, scheme),
    );
  }

  Widget _buildActualTabBar(BuildContext context, ColorScheme scheme) {
    final activeColor = scheme.primary;

    return TabBar(
      onTap: (index) => controller.selectRange(ReportRange.values[index]),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: CcBaseColors.transparent,
      splashFactory: NoSplash.splashFactory,
      overlayColor: WidgetStateProperty.all(CcBaseColors.transparent),
      indicator: BoxDecoration(
        color: activeColor.withValues(alpha: 0.08),
        borderRadius: context.brLg,
      ),
      labelColor: activeColor,
      unselectedLabelColor: scheme.onSurfaceVariant,
      labelStyle: context.ccTextTheme.labelMedium?.copyWith(
        fontWeight: CcTypographyParams.bold,
      ),
      labelPadding: EdgeInsets.zero,
      tabs: [
        Tab(text: el.tr(PrjLocaleKeys.report_weekly)),
        Tab(text: el.tr(PrjLocaleKeys.report_three_months)),
        Tab(text: el.tr(PrjLocaleKeys.report_yearly)),
      ],
    );
  }
}
