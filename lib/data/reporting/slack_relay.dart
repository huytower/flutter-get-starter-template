import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// The two Slack channels the app reports to. The Cloud Function maps each to
/// its own webhook, which only the server knows.
enum SlackRelayChannel { feedback, crash }

/// Sends a message to Slack through the `relaySlack` Cloud Function instead of
/// a webhook URL: that URL is a secret (anyone holding it can post to the
/// channel) and a mobile app cannot keep one. The function accepts only
/// requests carrying a valid App Check token, i.e. from this app.
class SlackRelay {
  SlackRelay({FirebaseFunctions? functions})
    : _functions = functions ?? FirebaseFunctions.instanceFor(region: region);

  /// Where `functions/index.js` is deployed.
  static const String region = 'asia-southeast1';

  static const String _tag = 'SlackRelay';

  final FirebaseFunctions _functions;

  /// Posts [text] to [channel]; `true` once the function accepted it. Never
  /// throws.
  Future<bool> post(SlackRelayChannel channel, String text) async {
    try {
      final result = await _functions.httpsCallable('relaySlack').call({
        'channel': channel.name,
        'text': text,
      });
      final hasSent = (result.data as Map?)?['ok'] == true;
      if (!hasSent) '❌ Slack relay refused the message'.Log(_tag);
      return hasSent;
    } catch (e) {
      '❌ Slack relay failed: $e'.Log(_tag);
      return false;
    }
  }
}
