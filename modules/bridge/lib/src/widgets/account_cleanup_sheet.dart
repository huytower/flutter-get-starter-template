import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/account_cleanup_controller.dart';
import 'account_cleanup_progress.dart';

class AccountCleanupSheet extends StatelessWidget {
  const AccountCleanupSheet({super.key, required this.controller});
  final AccountCleanupController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final hasFailed = controller.hasFailed.value;
    final hasCompleted = controller.hasCompleted.value;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: CcSheetCard(
        child: Padding(
          padding: EdgeInsets.all(context.respPadding(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasCompleted && controller.hasSignedOut.value) ...[
                        CcText(
                          el.tr(PrjLocaleKeys.account_cleanup_completed),
                          textStyle: context.ccTextTheme.titleLarge?.copyWith(
                            color: CcSheetTheme.of(context).highlightText,
                          ),
                        ),
                        const CcSpaceLG(),
                      ],
                      AccountCleanupProgress(
                        activeStep: controller.activeStep.value,
                        completedSteps: controller.completedSteps.value,
                        hasFailed: hasFailed,
                      ),
                      if (!hasCompleted) ...[
                        const CcSpaceLG(),
                        Semantics(
                          liveRegion: true,
                          child: CcText(
                            el.tr(_message()),
                            align: Alignment.center,
                            textAlign: TextAlign.center,
                            textStyle: context.ccTextTheme.bodyMedium,
                          ),
                        ),
                      ],
                      if (controller.hasWaitingLong.value) ...[
                        const CcSpaceSM(),
                        CcText(
                          el.tr(PrjLocaleKeys.account_cleanup_keep_open),
                          textAlign: TextAlign.center,
                          textStyle: context.ccTextTheme.bodySmall,
                        ),
                      ],
                      if (controller.hasRecoveryHint.value) ...[
                        const CcSpaceSM(),
                        CcText(
                          el.tr(PrjLocaleKeys.account_cleanup_recovery_hint),
                          textAlign: TextAlign.center,
                          textStyle: context.ccTextTheme.bodySmall,
                        ),
                      ],
                      if (hasFailed && !controller.hasRunning.value)
                        TextButton(
                          onPressed: controller.retryCleanup,
                          child: Text(
                            el.tr(PrjLocaleKeys.account_cleanup_retry),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const CcSpaceXL(),
              CcSubmitButton(
                hasSubmitting: false,
                hasEnabled: controller.canClose,
                onTap: controller.closeSheet,
                height: context.respDim(48).clamp(48.0, double.infinity),
                activeColor: context.ccColorScheme.primary,
                text: el.tr(PrjLocaleKeys.account_cleanup_close),
              ),
            ],
          ),
        ),
      ),
    );
  });

  String _message() {
    if (controller.hasFailed.value) return PrjLocaleKeys.account_cleanup_failed;
    if (controller.hasWaitingLong.value) {
      return PrjLocaleKeys.account_cleanup_taking_longer;
    }
    return switch (controller.stage.value) {
      AccountCleanupStage.idle ||
      AccountCleanupStage.saving => PrjLocaleKeys.account_cleanup_preparing,
      AccountCleanupStage.localData => PrjLocaleKeys.account_cleanup_local,
      AccountCleanupStage.stopping => PrjLocaleKeys.account_cleanup_stopping,
      AccountCleanupStage.persistence => PrjLocaleKeys.account_cleanup_cache,
      AccountCleanupStage.signingOut =>
        PrjLocaleKeys.account_cleanup_signing_out,
      AccountCleanupStage.failed => PrjLocaleKeys.account_cleanup_failed,
    };
  }
}
