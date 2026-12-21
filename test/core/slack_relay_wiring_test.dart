import 'package:cc_sdk/export_cc_sdk.dart';
import 'package:cc_sdk_firebase/export_cc_sdk_firebase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter_template/core/di/module/dependencies.dart';

class _Dependencies extends Dependencies {}

class _Relay implements CcFirebaseMessageRelay {
  final channels = <String>[];
  final messages = <String>[];
  @override
  Future<bool> send({required String channel, required String text}) async {
    channels.add(channel);
    messages.add(text);
    return true;
  }
}

class _Crashlytics implements CcFirebaseCrashReporter {
  int errors = 0;
  @override
  Future<void> log(String message) async {}
  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    required String reason,
    bool fatal = false,
  }) async {
    errors++;
  }
}

class _DeviceInfo implements CcDeviceInfoService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Attestation extends CcNoopAppAttestation {
  const _Attestation();
  @override
  Future<String> statusDescription() async => 'Verified';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'app routes feedback and crash to the correct callable channels',
    () async {
      final dependencies = _Dependencies();
      final relay = _Relay();
      final crashlytics = _Crashlytics();
      final feedback = dependencies.provideFeedbackReporter(relay);
      final crash = dependencies.provideCrashReporter(
        crashlytics,
        _DeviceInfo(),
        const _Attestation(),
        relay,
      );

      expect(
        await feedback.send(const CcFeedback(text: 'Relay wiring test')),
        isTrue,
      );
      await crash.recordError(
        StateError('Relay wiring test'),
        null,
        reason: 'test',
      );

      expect(relay.channels, ['feedback', 'crash']);
      expect(relay.messages.first, contains('Relay wiring test'));
      expect(relay.messages.last, contains('Error reported'));
      expect(crashlytics.errors, 1);
    },
  );
}
