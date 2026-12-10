import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../../../../core/currency/money_formatter.dart';
import '../../../../core/di/di.dart';
import '../../../wallet/presentation/get_x/wallet_controller.dart';
import '../get_x/reconciliation_controller.dart';
import '../get_x/reconciliation_counted_summary.dart';

class ReconciliationSummary extends StatelessWidget {
  /// Colors for the rows; null keeps the page's own text / primary / error.
  /// The floating card passes light ones because it sits on a dark fill.
  final Color? labelColor;
  final Color? balancedColor;
  final Color? mismatchColor;

  const ReconciliationSummary({
    super.key,
    this.labelColor,
    this.balancedColor,
    this.mismatchColor,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReconciliationController>();
    final walletController = Get.isRegistered<WalletController>()
        ? Get.find<WalletController>()
        : Get.put(getIt<WalletController>());
    final scheme = context.ccColorScheme;

    return Obx(() {
      final currencyCode = walletController.currencyCode.value;
      // Book total covers every wallet; the actual total only what was typed.
      final hasCounted = controller.countedCount > 0;
      final bookTotal = controller.systemTotal.value;
      final actualTotal = controller.countedActualTotal;
      // Off-by amount of the counted wallets only (not total vs partial sum).
      final diff = actualTotal - controller.countedBookTotal;
      final diffText = !hasCounted
          ? '-'
          : diff == 0
          ? el.tr(PrjLocaleKeys.reconciliation_balanced)
          : '${diff < 0 ? '-' : '+'}${formatCurrencyWithSymbol(diff.abs(), currencyCode: currencyCode)}';
      return Column(
        children: [
          _summaryRow(
            context,
            el.tr(PrjLocaleKeys.reconciliation_book_total),
            formatCurrencyWithSymbol(bookTotal, currencyCode: currencyCode),
          ),
          _summaryRow(
            context,
            el.tr(PrjLocaleKeys.reconciliation_actual_total),
            formatCurrencyWithSymbol(actualTotal, currencyCode: currencyCode),
          ),
          const CcSpaceXS(),
          _summaryRow(
            context,
            el.tr(PrjLocaleKeys.reconciliation_difference),
            diffText,
            color: !hasCounted
                ? labelColor
                : diff == 0
                ? balancedColor ?? scheme.primary
                : mismatchColor ?? scheme.error,
            isLarge: true,
          ),
        ],
      );
    });
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    Color? color,
    bool isLarge = false,
  }) {
    final style = isLarge
        ? context.ccTextTheme.titleMedium
        : context.ccTextTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          // A narrow window (flip cover, split view) shortens the label before
          // it can push the amount out, and shrinks a long amount to fit.
          Flexible(
            child: CcText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textStyle: style?.copyWith(color: labelColor),
            ),
          ),
          const CcSpaceSM(),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: CcText(
                value,
                maxLines: 1,
                textStyle: style?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color ?? labelColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
