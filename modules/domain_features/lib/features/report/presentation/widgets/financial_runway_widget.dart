import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';
import 'package:theme/export_theme.dart';

import '../../domain/entities/financial_runway_entity.dart';

class FinancialRunwayWidget extends StatelessWidget {
  const FinancialRunwayWidget({
    super.key,
    required this.runway,
    this.showChevron = true,
    this.hasDescription = true,
  });

  final FinancialRunwayEntity runway;
  final bool showChevron;

  /// The line under the banner; left out where the header is short.
  final bool hasDescription;

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(context);
    final statusIcon = _getStatusIcon(runway.status);
    final message = runway.status == FinancialRunwayStatus.insufficient
        ? el.tr(PrjLocaleKeys.report_runway_not_available)
        : el.tr(
            PrjLocaleKeys.report_runway_message,
            namedArgs: {
              'months': runway.months.toString(),
              'days': runway.days.toString(),
            },
          );

    return Column(
      children: [
        CcListBannerMedium(
          leadingIcon: statusIcon,
          title: message,
          color: statusColor,
          endColor: _getEndColor(context),
          description: runway.fixedMonthlyCost > 0
              ? el.tr(PrjLocaleKeys.report_runway_fixed_price_desc)
              : el.tr(PrjLocaleKeys.report_runway_no_fixed_price_desc),
          descriptionIcon: runway.fixedMonthlyCost > 0
              ? Icons.bolt_rounded
              : Icons.info_outline_rounded,
          suffixIcon: showChevron ? Icons.chevron_right : null,
          showChevron: false,
        ),
        if (hasDescription) ...[
          const CcSpaceSM(),
          _buildDescription(context, el.tr(PrjLocaleKeys.report_runway_desc_2)),
        ],
      ],
    );
  }

  IconData _getStatusIcon(FinancialRunwayStatus? status) {
    final s = status ?? FinancialRunwayStatus.excellent;
    return switch (s) {
      FinancialRunwayStatus.excellent => Icons.auto_awesome_rounded,
      FinancialRunwayStatus.good => Icons.sentiment_very_satisfied_rounded,
      FinancialRunwayStatus.safe => Icons.shield_rounded,
      FinancialRunwayStatus.caution => Icons.warning_amber_rounded,
      FinancialRunwayStatus.insufficient => Icons.info_outline_rounded,
    };
  }

  Widget _buildDescription(BuildContext context, String text) {
    return CcBouncing(
      onTap: () => CcDialogHelper.showMessageBottomSheet(
        context: context,
        title: el.tr(PrjLocaleKeys.report_safety_index),
        content: text,
        hasOnlyConfirm: true,
      ),
      borderRadius: context.brSm,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
          vertical: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        decoration: BoxDecoration(
          color: context.ccColorScheme.shadow.withValues(alpha: 0.1),
          borderRadius: context.brSm,
        ),
        child: Row(
          children: [
            Expanded(
              child: CcText(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textStyle: context.ccTextTheme.labelSmall?.copyWith(
                  color: context.ccColorScheme.onPrimary.withValues(alpha: 0.8),
                  fontSize: context.respFontSize(9),
                  shadows: [
                    Shadow(
                      color: context.ccColorScheme.shadow.withValues(
                        alpha: 0.3,
                      ),
                      offset: const Offset(0, 1),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
            const CcSpaceXS(),
            CcText(
              '... See more',
              textStyle: context.ccTextTheme.labelSmall?.copyWith(
                color: context.ccColorScheme.onPrimary,
                fontSize: context.respFontSize(9),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(BuildContext context) {
    final scheme = context.ccColorScheme;
    final status = runway.status ?? FinancialRunwayStatus.excellent;
    switch (status) {
      case FinancialRunwayStatus.excellent:
        return context.ccStatusColors.success;
      case FinancialRunwayStatus.good:
        return scheme.primary;
      case FinancialRunwayStatus.safe:
        return context.ccStatusColors.info;
      case FinancialRunwayStatus.caution:
        return scheme.error;
      case FinancialRunwayStatus.insufficient:
        // outline is a light grey in dark mode: light text on it was
        // unreadable.
        return scheme.mutedBanner;
    }
  }

  /// The banner gradient ends in white by default; in dark mode that washes
  /// out the light text of the neutral "insufficient data" state, so it ends
  /// in a dark grey instead. Other states are unchanged.
  Color? _getEndColor(BuildContext context) {
    final insufficient = runway.status == FinancialRunwayStatus.insufficient;
    return insufficient ? context.ccColorScheme.mutedBannerEnd : null;
  }
}
