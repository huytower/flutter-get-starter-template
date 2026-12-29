import 'dart:async';

import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

class AccountCleanupController extends GetxController
    with WidgetsBindingObserver {
  AccountCleanupController(this._progress, this._recover, this._retry)
    : stage = _progress.value.obs;

  final ValueListenable<AccountCleanupStage> _progress;
  final Future<void> Function() _recover;
  final Future<void> Function() _retry;
  final Rx<AccountCleanupStage> stage;
  final hasInitialized = false.obs;
  final hasFailed = false.obs;
  final hasRunning = false.obs;
  final hasWaitingLong = false.obs;
  final hasRecoveryHint = false.obs;
  final hasSheetVisible = false.obs;
  final hasCompleted = false.obs;
  final hasSignedOut = false.obs;
  final activeStep = 0.obs;
  final completedSteps = 0.obs;
  bool hasRouterBack = false;
  bool get hasBlocking => !hasInitialized.value || hasSheetVisible.value;

  @override
  Future<bool> didPopRoute() async => hasBlocking;

  Timer? _waitingTimer;
  Timer? _recoveryTimer;

  bool get canClose =>
      hasCompleted.value &&
      !hasRunning.value &&
      !hasFailed.value &&
      stage.value == AccountCleanupStage.idle;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _progress.addListener(_progressChanged);
    _progressChanged();
    unawaited(_run(_recover));
  }

  void _progressChanged() {
    final previous = stage.value;
    stage.value = _progress.value;
    if (stage.value == AccountCleanupStage.idle) {
      _cancelTimers();
      if (hasSheetVisible.value && previous != AccountCleanupStage.idle) {
        completedSteps.value = 3;
        hasSignedOut.value = previous == AccountCleanupStage.signingOut;
        hasCompleted.value = true;
      }
      return;
    }
    hasSheetVisible.value = true;
    hasCompleted.value = false;
    if (stage.value == AccountCleanupStage.failed) {
      hasFailed.value = true;
      _cancelTimers();
      return;
    }
    hasFailed.value = false;
    activeStep.value = switch (stage.value) {
      AccountCleanupStage.stopping || AccountCleanupStage.persistence => 1,
      AccountCleanupStage.signingOut => 2,
      _ => 0,
    };
    completedSteps.value = activeStep.value;
    _waitingTimer ??= Timer(const Duration(seconds: 15), () {
      if (!isClosed) hasWaitingLong.value = true;
    });
    _recoveryTimer ??= Timer(const Duration(seconds: 45), () {
      if (!isClosed) hasRecoveryHint.value = true;
    });
  }

  void closeSheet() {
    if (canClose) hasSheetVisible.value = false;
  }

  Future<void> retryCleanup() =>
      hasFailed.value ? _run(_retry) : Future.value();

  Future<void> _run(Future<void> Function() action) async {
    if (hasRunning.value || isClosed) return;
    hasRunning.value = true;
    hasFailed.value = false;
    try {
      await action();
      if (!isClosed) hasInitialized.value = true;
    } catch (_) {
      if (!isClosed) {
        hasFailed.value = true;
        hasSheetVisible.value = true;
        _cancelTimers();
      }
    } finally {
      if (!isClosed) hasRunning.value = false;
    }
  }

  void _cancelTimers() {
    _waitingTimer?.cancel();
    _recoveryTimer?.cancel();
    _waitingTimer = null;
    _recoveryTimer = null;
    hasWaitingLong.value = false;
    hasRecoveryHint.value = false;
  }

  @override
  void onClose() {
    _cancelTimers();
    _progress.removeListener(_progressChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
