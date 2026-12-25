import 'dart:io';

import 'package:app_config/export_app_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'uses OS error codes, not words, for transient access and disk failure',
    () {
      final unknown = HiveEncryptionRecoveryException.from(
        const FileSystemException('locked corrupt no space'),
      );
      expect(unknown.kind, HiveStorageFailureKind.unknown);
      for (final code in [28, 112]) {
        expect(
          HiveEncryptionRecoveryException.from(
            FileSystemException('anything', '', OSError('anything', code)),
          ).kind,
          HiveStorageFailureKind.noSpace,
        );
      }
      expect(
        HiveEncryptionRecoveryException.from(
          const FileSystemException('anything', '', OSError('anything', 13)),
        ).kind,
        HiveStorageFailureKind.temporarilyUnavailable,
      );
    },
  );

  test(
    'recognizes secure-storage Darwin OSStatus without parsing its message',
    () {
      final failure = HiveEncryptionRecoveryException.from(
        PlatformException(
          code: 'Unexpected security result code',
          details: -25308,
          message: 'opaque',
        ),
      );
      expect(failure.kind, HiveStorageFailureKind.temporarilyUnavailable);
      expect(failure.hasRetry, isTrue);
      expect(
        HiveEncryptionRecoveryException.from(
          PlatformException(code: 'read', message: 'Device locked'),
        ).kind,
        HiveStorageFailureKind.unknown,
      );
    },
  );

  test('hard recovery failures do not offer retry or reveal their cause', () {
    final error = HiveEncryptionRecoveryException(
      'Key unavailable',
      cause: StateError('secret path or token'),
      kind: HiveStorageFailureKind.keyUnavailable,
    );
    expect(error.hasRetry, isFalse);
    expect(error.toString(), isNot(contains('secret')));
    expect(
      identical(HiveEncryptionRecoveryException.from(error), error),
      isTrue,
    );
    expect(
      HiveEncryptionRecoveryException.from(
        const FormatException('bad marker'),
      ).kind,
      HiveStorageFailureKind.inconsistentState,
    );
  });
}
