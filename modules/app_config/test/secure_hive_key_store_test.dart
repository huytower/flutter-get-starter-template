import 'dart:convert';

import 'package:app_config/export_app_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  String? value;
  final calls = <MethodCall>[];
  setUp(() {
    value = null;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return call.method == 'read' ? value : null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'reads a key without enabling the Android reset-on-error path',
    () async {
      value = base64Encode(List.filled(32, 7));
      expect(await SecureHiveKeyStore().readKey(), List.filled(32, 7));
      final arguments = calls.single.arguments as Map;
      expect((arguments['options'] as Map)['resetOnError'], 'false');
    },
  );

  test('only an absent key returns null', () async {
    expect(await SecureHiveKeyStore().readKey(), isNull);
    for (final invalid in [
      'not base64!',
      base64Encode([1, 2]),
      '',
    ]) {
      value = invalid;
      await expectLater(
        SecureHiveKeyStore().readKey(),
        throwsA(
          isA<HiveEncryptionRecoveryException>().having(
            (e) => e.kind,
            'kind',
            HiveStorageFailureKind.keyUnavailable,
          ),
        ),
      );
    }
    expect(calls.where((call) => call.method != 'read'), isEmpty);
  });
}
