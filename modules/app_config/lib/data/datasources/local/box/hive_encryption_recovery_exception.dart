import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hive_ce/hive_ce.dart';

import 'hive_storage_failure_kind.dart';

/// Retains the cause for local diagnosis, but exposes only a safe category to UI.
class HiveEncryptionRecoveryException implements Exception {
  HiveEncryptionRecoveryException(
    this.message, {
    this.cause,
    this.kind = HiveStorageFailureKind.unknown,
  });

  factory HiveEncryptionRecoveryException.from(Object error) {
    if (error is HiveEncryptionRecoveryException) return error;
    final kind = switch (error) {
      FileSystemException(osError: OSError(errorCode: 28 || 112)) =>
        HiveStorageFailureKind.noSpace,
      FileSystemException(osError: OSError(errorCode: 1 || 13)) =>
        HiveStorageFailureKind.temporarilyUnavailable,
      // flutter_secure_storage_darwin returns OSStatus as numeric details.
      PlatformException(
        code: 'Unexpected security result code',
        details: -25308 || -25291,
      ) =>
        HiveStorageFailureKind.temporarilyUnavailable,
      FormatException() => HiveStorageFailureKind.inconsistentState,
      HiveError() => HiveStorageFailureKind.unreadableData,
      _ => HiveStorageFailureKind.unknown,
    };
    return HiveEncryptionRecoveryException(
      'Storage initialization failed',
      cause: error,
      kind: kind,
    );
  }

  final String message;
  final Object? cause;
  final HiveStorageFailureKind kind;

  bool get hasRetry => switch (kind) {
    HiveStorageFailureKind.temporarilyUnavailable ||
    HiveStorageFailureKind.noSpace ||
    HiveStorageFailureKind.unknown => true,
    _ => false,
  };

  @override
  String toString() => 'HiveEncryptionRecoveryException: $message';
}
