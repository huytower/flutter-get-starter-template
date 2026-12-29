import 'dart:async';

import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class AccountCleanupController extends GetxController {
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
  Timer? _waitingTimer;

  @override
  void onInit() {
    super.onInit();
    _progress.addListener(_progressChanged);
    _progressChanged();
    unawaited(_run(_recover));
  }

  void _progressChanged() {
    stage.value = _progress.value;
    if (stage.value == AccountCleanupStage.idle) {
      _waitingTimer?.cancel();
      _waitingTimer = null;
      hasWaitingLong.value = false;
    } else {
      _waitingTimer ??= Timer(const Duration(seconds: 15), () {
        if (!isClosed) hasWaitingLong.value = true;
      });
    }
  }

  Future<void> retryCleanup() => _run(_retry);

  Future<void> _run(Future<void> Function() action) async {
    if (hasRunning.value || isClosed) return;
    hasRunning.value = true;
    hasFailed.value = false;
    try {
      await action();
      if (!isClosed) hasInitialized.value = true;
    } catch (_) {
      if (!isClosed) hasFailed.value = true;
    } finally {
      if (!isClosed) hasRunning.value = false;
    }
  }

  @override
  void onClose() {
    _waitingTimer?.cancel();
    _progress.removeListener(_progressChanged);
    super.onClose();
  }
}
