import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

import 'account_cleanup_art.dart';

class AccountCleanupProgress extends StatelessWidget {
  const AccountCleanupProgress({
    super.key,
    required this.activeStep,
    required this.completedSteps,
    required this.hasFailed,
  });
  final int activeStep;
  final int completedSteps;
  final bool hasFailed;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final artWidth = context
          .respDim(76)
          .clamp(0.0, constraints.maxWidth * .25);
      return Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(right: artWidth + context.respDim(8)),
            child: Column(
              children: [
                for (var index = 0; index < 3; index++) ...[
                  if (index > 0) const CcSpaceSM(),
                  _row(context, index),
                ],
              ],
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: artWidth,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                height: context.respDim(100),
                child: RepaintBoundary(
                  child: AccountCleanupArt(
                    key: ValueKey('bin_$completedSteps'),
                    completedSteps: completedSteps,
                  ),
                ),
              ),
            ),
          ),
          if (completedSteps > 0 && !MediaQuery.disableAnimationsOf(context))
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AccountCleanupArt(
                    key: ValueKey(completedSteps),
                    completedSteps: completedSteps,
                    hasFlyingPaper: true,
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _row(BuildContext context, int index) {
    final hasDone = index < completedSteps;
    final hasActive = !hasDone && index == activeStep;
    final hasError = hasActive && hasFailed;
    final color = hasDone
        ? context.ccStatusColors.success
        : hasError
        ? context.ccStatusColors.error
        : hasActive
        ? context.ccColorScheme.primary
        : context.ccColorScheme.onSurfaceVariant;
    final labels = [
      PrjLocaleKeys.account_cleanup_device_data,
      PrjLocaleKeys.account_cleanup_temporary_data,
      PrjLocaleKeys.account_cleanup_session,
    ];
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      width: double.infinity,
      padding: EdgeInsets.all(context.respPadding(12)),
      decoration: BoxDecoration(
        color: context.ccColorScheme.surfaceContainerHighest.withValues(
          alpha: .5,
        ),
        borderRadius: context.brMd,
      ),
      child: Row(
        children: [
          if (hasActive && !hasFailed)
            SizedBox.square(
              dimension: context.respDim(20),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
                value: MediaQuery.disableAnimationsOf(context) ? .75 : null,
              ),
            )
          else
            CcPackIcon(
              hasDone
                  ? Icons.check_circle_rounded
                  : hasError
                  ? Icons.error_outline_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: color,
              size: context.respDim(20),
            ),
          const CcSpaceSM(),
          Expanded(
            child: CcText(
              el.tr(labels[index]),
              textStyle: context.ccTextTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
