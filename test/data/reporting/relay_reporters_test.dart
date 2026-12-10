import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/data/reporting/relay_crash_reporter.dart';
import 'package:mobile_flutter_template/data/reporting/relay_feedback_reporter.dart';
import 'package:mobile_flutter_template/data/reporting/slack_relay.dart';

class _Relay implements SlackRelay {
  final List<(SlackRelayChannel, String)> posted = [];
  bool accepts = true;

  @override
  Future<bool> post(SlackRelayChannel channel, String text) async {
    posted.add((channel, text));
    return accepts;
  }
}

void main() {
  late _Relay relay;

  setUp(() => relay = _Relay());

  group('RelayFeedbackReporter', () {
    const feedback = CcFeedback(rating: 4, text: 'Nice app');

    test('posts the rating to the feedback channel', () async {
      final sent = await RelayFeedbackReporter(relay).send(feedback);

      expect(sent, isTrue);
      final (channel, text) = relay.posted.single;
      expect(channel, SlackRelayChannel.feedback);
      expect(text, contains('4.0/5'));
      expect(text, contains('Nice app'));
    });

    test('drops the same feedback sent again at once (double tap)', () async {
      final reporter = RelayFeedbackReporter(relay);

      await reporter.send(feedback);
      final second = await reporter.send(feedback);

      expect(second, isFalse);
      expect(relay.posted, hasLength(1));
    });

    test('reports a refused message as not sent', () async {
      relay.accepts = false;

      expect(await RelayFeedbackReporter(relay).send(feedback), isFalse);
    });
  });

  group('RelayCrashReporter', () {
    Future<void> record(RelayCrashReporter reporter, Object error) =>
        reporter.recordError(error, StackTrace.current, reason: 'test');

    test('posts an error to the crash channel', () async {
      await record(RelayCrashReporter(relay), StateError('boom'));

      final (channel, text) = relay.posted.single;
      expect(channel, SlackRelayChannel.crash);
      expect(text, contains('boom'));
    });

    test('posts the same error once within the throttle window', () async {
      final reporter = RelayCrashReporter(relay);

      await record(reporter, StateError('boom'));
      await record(reporter, StateError('boom'));
      await record(reporter, StateError('another'));

      expect(relay.posted, hasLength(2));
    });

    test('an error the relay refused is tried again next time', () async {
      final reporter = RelayCrashReporter(relay);
      relay.accepts = false;
      await record(reporter, StateError('boom'));
      relay.accepts = true;
      await record(reporter, StateError('boom'));

      expect(relay.posted, hasLength(2));
    });

    test('ignored errors are not posted', () async {
      final reporter = RelayCrashReporter(
        relay,
        ignoredErrors: [RegExp('Too many attempts')],
      );

      await record(
        reporter,
        Exception('firebase_app_check: Too many attempts'),
      );

      expect(relay.posted, isEmpty);
    });
  });
}
