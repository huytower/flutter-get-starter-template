import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/reconciliation_controller.dart';
import '../get_x/reconciliation_counted_summary.dart';

/// Compact "2/3 wallets matched" label over a short progress bar, for the
/// right side of the app bar. Only wallets the user has counted can be
/// matched.
class ReconciliationProgressBar extends StatelessWidget {
  const ReconciliationProgressBar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReconciliationController>();
    final scheme = context.ccColorScheme;

    return Obx(() {
      final total = controller.balances.length;
      final matched = controller.matchedCount;
      final progress = total == 0 ? 0.0 : matched / total;

      return SizedBox(
        width: context.respDim(96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: CcText(
                el.tr(
                  PrjLocaleKeys.reconciliation_progress,
                  namedArgs: {'matched': '$matched', 'total': '$total'},
                ),
                maxLines: 1,
                textStyle: context.ccTextTheme.labelSmall?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: CcTypographyParams.bold,
                ),
              ),
            ),
            const CcSpaceXS(),
            ClipRRect(
              borderRadius: context.brXs,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: context.respDim(6),
                  backgroundColor: scheme.onPrimary.withValues(alpha: 0.25),
                  valueColor: AlwaysStoppedAnimation(scheme.primaryContainer),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
