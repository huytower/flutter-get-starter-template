import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../get_x/account_cleanup_controller.dart';
import 'account_cleanup_sheet.dart';

/// Keeps the router mounted while a non-dismissible cleanup sheet covers it.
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
      final hasBlocking =
          !controller.hasInitialized.value || controller.hasSheetVisible.value;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          NavigationNotification(
            canHandlePop: controller.hasBlocking || controller.hasRouterBack,
          ).dispatch(context);
        }
      });
      return PopScope(
        canPop: !hasBlocking,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (controller.hasInitialized.value)
              ExcludeSemantics(
                excluding: hasBlocking,
                child: ExcludeFocus(
                  excluding: hasBlocking,
                  child: IgnorePointer(
                    ignoring: hasBlocking,
                    child: NotificationListener<NavigationNotification>(
                      onNotification: (notification) {
                        controller.hasRouterBack = notification.canHandlePop;
                        NavigationNotification(
                          canHandlePop:
                              controller.hasBlocking ||
                              notification.canHandlePop,
                        ).dispatch(context);
                        return true;
                      },
                      child: child,
                    ),
                  ),
                ),
              ),
            if (hasBlocking) ...[
              Positioned.fill(
                child: ModalBarrier(
                  key: const ValueKey('account_cleanup_barrier'),
                  dismissible: false,
                  color: Theme.of(
                    context,
                  ).colorScheme.scrim.withValues(alpha: .45),
                ),
              ),
              Positioned.fill(
                child: DisplayFeatureSubScreen(
                  anchorPoint: Offset.zero,
                  child: SafeArea(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: AccountCleanupSheet(controller: controller),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
