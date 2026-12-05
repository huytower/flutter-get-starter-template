import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../../domain/entities/reconciliation_entity.dart';

/// Summary card for a past reconciliation in the history list. Same look as
/// the wallet tiles: tinted by outcome (green balanced, red off), icon + title
/// header, then the totals and a status pill.
class ReconciliationHistoryCard extends StatelessWidget {
  final ReconciliationEntity reconciliation;

  /// Shows an undo button on the card; null for a record that can't be undone.
  final VoidCallback? onUndo;

  const ReconciliationHistoryCard({
    super.key,
    required this.reconciliation,
    this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    final walletController = Get.isRegistered<WalletController>()
        ? Get.find<WalletController>()
        : Get.put(getIt<WalletController>());
    final scheme = context.ccColorScheme;
    final toneColor = reconciliation.hasBalanced
        ? scheme.primary
        : scheme.error;

    return Obx(() {
      final currencyCode = walletController.currencyCode.value;
      return Container(
        margin: EdgeInsets.only(bottom: context.respDim(12)),
        padding: EdgeInsets.all(context.respPadding(CcPaddingParams.SPACE_MD)),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            toneColor.withValues(alpha: 0.05),
            scheme.surface,
          ),
          borderRadius: context.brLg,
          border: Border.all(color: toneColor.withValues(alpha: 0.25)),
          boxShadow: [
            BoxShadow(
              color: scheme.onSurface.withValues(alpha: 0.04),
              blurRadius: context.respDim(10),
              offset: Offset(0, context.respDim(4)),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, scheme, toneColor),
            const CcSpaceSM(),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.respPadding(CcPaddingParams.SPACE_MD),
                vertical: context.respPadding(CcPaddingParams.SPACE_SM),
              ),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.7),
                borderRadius: context.brMd,
              ),
              child: Column(
                children: [
                  _row(
                    context,
                    el.tr(PrjLocaleKeys.reconciliation_book),
                    formatShortCurrencyWithSymbol(
                      reconciliation.systemTotal,
                      currencyCode: currencyCode,
                    ),
                  ),
                  _row(
                    context,
                    el.tr(PrjLocaleKeys.reconciliation_actual),
                    formatShortCurrencyWithSymbol(
                      reconciliation.actualTotal,
                      currencyCode: currencyCode,
                    ),
                  ),
                ],
              ),
            ),
            const CcSpaceSM(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: _statusChip(context, toneColor, currencyCode)),
                if (onUndo != null) _undoButton(context),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildHeader(
    BuildContext context,
    ColorScheme scheme,
    Color toneColor,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(context.respDim(6)),
          decoration: BoxDecoration(
            color: toneColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const CcIconToken(Icons.event_available_rounded, size: 22),
        ),
        SizedBox(width: context.respPadding(CcPaddingParams.SPACE_SM)),
        Expanded(
          child: CcText(
            el.tr(
              PrjLocaleKeys.reconciliation_week,
              namedArgs: {
                'week': reconciliation.week.toString(),
                'year': reconciliation.year.toString(),
              },
            ),
            align: Alignment.centerLeft,
            textAlign: TextAlign.start,
            textStyle: context.ccTextTheme.titleSmall?.copyWith(
              fontWeight: CcTypographyParams.bold,
            ),
          ),
        ),
        CcText(
          '${reconciliation.date.day}/${reconciliation.date.month}/${reconciliation.date.year}',
          textStyle: context.ccTextTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _statusChip(BuildContext context, Color color, String currencyCode) {
    final diff = reconciliation.difference;
    final hasBalanced = reconciliation.hasBalanced;
    final label = hasBalanced
        ? el.tr(PrjLocaleKeys.reconciliation_balanced)
        : el.tr(
            diff > 0
                ? PrjLocaleKeys.reconciliation_surplus
                : PrjLocaleKeys.reconciliation_deficit,
            namedArgs: {
              'amount': formatShortCurrencyWithSymbol(
                diff.abs(),
                currencyCode: currencyCode,
              ),
            },
          );
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
        vertical: context.respPadding(CcPaddingParams.SPACE_XS),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(context.respDim(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasBalanced ? Icons.check_circle_rounded : Icons.error_rounded,
            size: context.respIconSize(baseSize: 14),
            color: color,
          ),
          const CcSpaceXS(),
          Flexible(
            child: CcText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: CcTypographyParams.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _undoButton(BuildContext context) {
    final color = context.ccColorScheme.error;
    return CcBouncing(
      onTap: onUndo,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.respPadding(CcPaddingParams.SPACE_SM),
          vertical: context.respPadding(CcPaddingParams.SPACE_XS),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(context.respDim(999)),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.undo_rounded,
              size: context.respIconSize(baseSize: 14),
              color: color,
            ),
            const CcSpaceXS(),
            CcText(
              el.tr(PrjLocaleKeys.reconciliation_undo),
              textStyle: context.ccTextTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: CcTypographyParams.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CcText(label, textStyle: context.ccTextTheme.bodySmall),
          CcText(
            value,
            textStyle: context.ccTextTheme.bodySmall?.copyWith(
              fontWeight: CcTypographyParams.bold,
            ),
          ),
        ],
      ),
    );
  }
}
