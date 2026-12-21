import 'dart:async';

import 'package:cc_sdk_ui/export_cc_sdk_ui.dart';
import 'package:domain_features/core/data/sync/account_cleanup_stage.dart';
import 'package:easy_localization/easy_localization.dart' as el;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:message/export_message.dart';

/// Keeps router state mounted during logout and defers first mount until recovery.
class AccountCleanupGate extends StatefulWidget {
  const AccountCleanupGate({super.key, required this.progress, required this.recover,
    required this.retry, required this.child});
  final ValueListenable<AccountCleanupStage> progress;
  final Future<void> Function() recover;
  final Future<void> Function() retry;
  final Widget child;

  @override
  State<AccountCleanupGate> createState() => _AccountCleanupGateState();
}

class _AccountCleanupGateState extends State<AccountCleanupGate> {
  bool _hasInitialized = false;
  bool _hasFailed = false;
  bool _hasRunning = false;
  bool _hasWaitingLong = false;
  Timer? _waitingTimer;

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_progressChanged);
    unawaited(_run(widget.recover));
  }

  void _progressChanged() {
    if (widget.progress.value == AccountCleanupStage.idle) {
      _waitingTimer?.cancel();
      _hasWaitingLong = false;
    } else {
      _waitingTimer ??= Timer(const Duration(seconds: 15), () {
        if (mounted) setState(() => _hasWaitingLong = true);
      });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_hasRunning) return;
    setState(() { _hasRunning = true; _hasFailed = false; });
    try {
      await action();
      if (mounted) setState(() => _hasInitialized = true);
    } catch (_) {
      if (mounted) setState(() => _hasFailed = true);
    } finally {
      if (mounted) setState(() => _hasRunning = false);
    }
  }

  @override
  void dispose() {
    _waitingTimer?.cancel();
    widget.progress.removeListener(_progressChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AccountCleanupStage>(
    valueListenable: widget.progress,
    builder: (context, stage, _) {
      final hasFailed = _hasFailed || stage == AccountCleanupStage.failed;
      final hasBlocking = !_hasInitialized || _hasRunning || hasFailed || stage != AccountCleanupStage.idle;
      return PopScope(
        canPop: !hasBlocking,
        child: Stack(children: [
          if (_hasInitialized) Offstage(offstage: hasBlocking, child: widget.child),
          if (hasBlocking) Positioned.fill(child: Material(
            color: context.ccColorScheme.surface,
            child: CcSideSafeArea(padVertical: true, child: Center(
              child: CcMaxWidth.content(child: Padding(
                padding: EdgeInsets.all(context.respPadding(24)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (!hasFailed) const CircularProgressIndicator(),
                  const CcSpaceLG(),
                  CcText(el.tr(_message(stage, hasFailed)), textStyle: context.ccTextTheme.bodyLarge,
                    textAlign: TextAlign.center),
                  if (_hasWaitingLong && !hasFailed) ...[
                    const CcSpaceMD(),
                    CcText(el.tr(PrjLocaleKeys.account_cleanup_waiting),
                      textStyle: context.ccTextTheme.bodyMedium, textAlign: TextAlign.center),
                  ],
                  if (hasFailed && !_hasRunning) ...[
                    const CcSpaceLG(),
                    TextButton(onPressed: () => _run(widget.retry),
                      child: Text(el.tr(PrjLocaleKeys.account_cleanup_retry))),
                  ],
                ]),
              )),
            )),
          )),
        ]),
      );
    },
  );

  String _message(AccountCleanupStage stage, bool hasFailed) {
    if (hasFailed) return PrjLocaleKeys.account_cleanup_failed;
    return switch (stage) {
      AccountCleanupStage.idle || AccountCleanupStage.saving => PrjLocaleKeys.account_cleanup_preparing,
      AccountCleanupStage.localData => PrjLocaleKeys.account_cleanup_local,
      AccountCleanupStage.stopping => PrjLocaleKeys.account_cleanup_stopping,
      AccountCleanupStage.persistence => PrjLocaleKeys.account_cleanup_cache,
      AccountCleanupStage.signingOut => PrjLocaleKeys.account_cleanup_signing_out,
      AccountCleanupStage.failed => PrjLocaleKeys.account_cleanup_failed,
    };
  }
}
