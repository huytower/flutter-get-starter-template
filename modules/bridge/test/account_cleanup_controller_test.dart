import 'dart:async';

import 'package:bridge/src/get_x/account_cleanup_controller.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('completion waits for recovery and close must be explicit', (
    tester,
  ) async {
    final progress = ValueNotifier(AccountCleanupStage.signingOut);
    final recovery = Completer<void>();
    final controller = AccountCleanupController(
      progress,
      () => recovery.future,
      () async {},
    );
    controller.onStart();
    progress.value = AccountCleanupStage.idle;
    expect(controller.canClose, isFalse);
    recovery.complete();
    await tester.pump();
    expect(controller.canClose, isTrue);
    expect(controller.hasSheetVisible.value, isTrue);
    controller.closeSheet();
    expect(controller.hasSheetVisible.value, isFalse);
    progress.value = AccountCleanupStage.localData;
    expect(controller.canClose, isFalse);
    expect(controller.hasSheetVisible.value, isTrue);
    controller.onDelete();
    progress.dispose();
  });

  testWidgets('long native work never enables close or concurrent retry', (
    tester,
  ) async {
    var retries = 0;
    final progress = ValueNotifier(AccountCleanupStage.idle);
    final controller = AccountCleanupController(
      progress,
      () async {},
      () async {
        retries++;
      },
    );
    controller.onStart();
    await tester.pump();
    progress.value = AccountCleanupStage.stopping;
    await tester.pump(const Duration(seconds: 46));
    expect(controller.hasWaitingLong.value, isTrue);
    expect(controller.hasRecoveryHint.value, isTrue);
    expect(controller.canClose, isFalse);
    await controller.retryCleanup();
    expect(retries, 0);
    controller.onDelete();
    progress.dispose();
  });

  testWidgets(
    'waiting message resets for each cleanup and listener is released',
    (tester) async {
      final progress = ValueNotifier(AccountCleanupStage.idle);
      final controller = AccountCleanupController(
        progress,
        () async {},
        () async {},
      );
      controller.onStart();
      await tester.pump();
      expect(controller.hasInitialized.value, isTrue);
      progress.value = AccountCleanupStage.stopping;
      await tester.pump(const Duration(seconds: 15));
      expect(controller.hasWaitingLong.value, isTrue);
      progress.value = AccountCleanupStage.idle;
      expect(controller.hasWaitingLong.value, isFalse);
      progress.value = AccountCleanupStage.persistence;
      await tester.pump(const Duration(seconds: 15));
      expect(controller.hasWaitingLong.value, isTrue);
      controller.onDelete();
      progress.value = AccountCleanupStage.idle;
      expect(controller.stage.value, isNot(AccountCleanupStage.idle));
      progress.dispose();
    },
  );

  testWidgets(
    'failed recovery can retry and ignores completion after disposal',
    (tester) async {
      final progress = ValueNotifier(AccountCleanupStage.failed);
      final retry = Completer<void>();
      final controller = AccountCleanupController(progress, () async {
        throw StateError('cleanup failed');
      }, () => retry.future);
      controller.onStart();
      await tester.pump();
      expect(controller.hasFailed.value, isTrue);
      final pending = controller.retryCleanup();
      expect(controller.hasRunning.value, isTrue);
      controller.onDelete();
      retry.complete();
      await pending;
      expect(controller.hasInitialized.value, isFalse);
      progress.value = AccountCleanupStage.idle;
      expect(controller.stage.value, isNot(AccountCleanupStage.idle));
      progress.dispose();
    },
  );
}
