import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_slack/export_cc_sdk_slack.dart';

import 'slack_relay.dart';

/// [CcCrashReporter] that posts each recorded error to the team's #crash Slack
/// channel through [SlackRelay]; same message and rules as
/// [CcSlackCrashReporter]: the same error (its first line) is posted at most
/// once per [throttleWindow], and errors matching [ignoredErrors] are not
/// posted (the other reporters of a composite still get them). Never throws.
class RelayCrashReporter implements CcCrashReporter {
  RelayCrashReporter(
    this._relay, {
    this.deviceInfo,
    this.attestation,
    this.ignoredErrors = const [],
  });

  static const Duration throttleWindow = Duration(minutes: 5);

  final SlackRelay _relay;
  final CcDeviceInfoService? deviceInfo;
  final CcAppAttestation? attestation;
  final List<Pattern> ignoredErrors;

  final Map<String, DateTime> _lastSent = {};

  @override
  Future<void> log(String message) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
    bool fatal = false,
  }) async {
    try {
      final text = error.toString();
      if (ignoredErrors.any(text.contains)) return;

      final key = text.split('\n').first.trim();
      final now = DateTime.now();
      final last = _lastSent[key];
      if (last != null && now.difference(last) < throttleWindow) return;

      final message = CcSlackCrashReporter.format(
        error,
        stackTrace,
        reason: reason,
        fatal: fatal,
        device: await _deviceSummary(),
        appCheck: await attestation?.statusDescription() ?? 'n/a',
        time: now,
      );
      if (await _relay.post(SlackRelayChannel.crash, message)) {
        _lastSent[key] = now;
      }
    } catch (e) {
      '❌ Failed to send error alert: $e'.Log('RelayCrashReporter');
    }
  }

  Future<String> _deviceSummary() async {
    final helper = deviceInfo;
    if (helper == null) return 'n/a';
    try {
      final d = await helper.getDeviceEntity();
      final model = [d.brand, d.model].whereType<String>().join(' ').trim();
      final os = [d.osName, d.osVersion].whereType<String>().join(' ').trim();
      return '*app version*: `${d.appVersion ?? 'n/a'}`; '
          '*device model*: `${model.isEmpty ? 'n/a' : model}`; '
          '*os version*: `${os.isEmpty ? 'n/a' : os}`';
    } catch (_) {
      return 'n/a';
    }
  }
}
