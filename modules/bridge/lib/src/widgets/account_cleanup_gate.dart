import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:message/export_message.dart';

import '../get_x/account_cleanup_controller.dart';

/// Keeps router state mounted during logout and defers first mount until recovery.
class AccountCleanupGate extends StatelessWidget {
  const AccountCleanupGate({
    super.key,
    required this.progress,
    required this.recover,
    required this.retry,
    required this.child,
  });
  final ValueListenable<AccountCleanupStage> progress;
  final Future<void> Function() recover;
  final Future<void> Function() retry;
  final Widget child;

  @override
  Widget build(BuildContext context) => GetX<AccountCleanupController>(
    global: false,
    dispose: (state) => state.controller?.onDelete(),
    init: AccountCleanupController(progress, recover, retry),
    builder: (controller) {
      final stage = controller.stage.value;
      final hasFailed =
          controller.hasFailed.value || stage == AccountCleanupStage.failed;
      final hasBlocking =
          !controller.hasInitialized.value ||
          controller.hasRunning.value ||
          hasFailed ||
          stage != AccountCleanupStage.idle;
      return PopScope(
        canPop: !hasBlocking,
        child: Stack(
          children: [
            if (controller.hasInitialized.value)
              Offstage(offstage: hasBlocking, child: child),
            if (hasBlocking)
              Positioned.fill(
                child: Material(
                  color: context.ccColorScheme.surface,
                  child: CcSideSafeArea(
                    padVertical: true,
                    child: Center(
                      child: CcMaxWidth.content(
                        child: Padding(
                          padding: EdgeInsets.all(context.respPadding(24)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!hasFailed) const CircularProgressIndicator(),
                              const CcSpaceLG(),
                              CcText(
                                el.tr(_message(stage, hasFailed)),
                                textStyle: context.ccTextTheme.bodyLarge,
                                textAlign: TextAlign.center,
                              ),
                              if (controller.hasWaitingLong.value &&
                                  !hasFailed) ...[
                                const CcSpaceMD(),
                                CcText(
                                  el.tr(PrjLocaleKeys.account_cleanup_waiting),
                                  textStyle: context.ccTextTheme.bodyMedium,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                              if (hasFailed &&
                                  !controller.hasRunning.value) ...[
                                const CcSpaceLG(),
                                TextButton(
                                  onPressed: controller.retryCleanup,
                                  child: Text(
                                    el.tr(PrjLocaleKeys.account_cleanup_retry),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  String _message(AccountCleanupStage stage, bool hasFailed) {
    if (hasFailed) return PrjLocaleKeys.account_cleanup_failed;
    return switch (stage) {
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
