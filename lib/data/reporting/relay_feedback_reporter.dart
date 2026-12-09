import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_slack/export_cc_sdk_slack.dart';

import 'slack_relay.dart';

/// [CcFeedbackReporter] that sends ratings and feedback to the team's Slack
/// channel through [SlackRelay]. The message is the one
/// [CcSlackFeedbackReporter] writes; an identical one sent again within
/// [CcSlackFeedbackReporter.duplicateWindow] (a double tap) is dropped.
class RelayFeedbackReporter implements CcFeedbackReporter {
  RelayFeedbackReporter(this._relay);

  final SlackRelay _relay;
  String? _lastMessage;
  DateTime? _lastSentAt;

  @override
  Future<bool> send(
    CcFeedback feedback, {
    CcFeedbackLabels labels = CcFeedbackLabels.english,
  }) async {
    final message = CcSlackFeedbackReporter.format(feedback, labels);
    final now = DateTime.now();
    final lastSentAt = _lastSentAt;
    if (_lastMessage == message &&
        lastSentAt != null &&
        now.difference(lastSentAt) < CcSlackFeedbackReporter.duplicateWindow) {
      return false;
    }
    _lastMessage = message;
    _lastSentAt = now;

    return _relay.post(SlackRelayChannel.feedback, message);
  }
}
