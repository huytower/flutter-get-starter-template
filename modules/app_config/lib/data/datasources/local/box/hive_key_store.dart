import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'hive_encryption_recovery_exception.dart';
import 'hive_storage_failure_kind.dart';

/// Abstraction for storing the 256-bit Hive master key in OS-backed secure
/// storage (Android Keystore / iOS Keychain) or an in-memory fake for tests.
abstract interface class HiveKeyStore {
  Future<List<int>?> readKey();
  Future<void> writeKey(List<int> key);

  static List<int> generateKey() {
    final random = Random.secure();
    return List<int>.generate(32, (_) => random.nextInt(256));
  }
}

/// Production [HiveKeyStore] backed by [FlutterSecureStorage].
///
/// Uses `first_unlock_this_device` on iOS so background sync continues after
/// first unlock while keeping the key bound to this device (excluded from
/// iCloud backup).
class SecureHiveKeyStore implements HiveKeyStore {
  SecureHiveKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const String _keyName = 'cc_hive_master_key_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<List<int>?> readKey() async {
    final raw = await _storage.read(key: _keyName);
    if (raw == null) return null;
    try {
      final bytes = base64Decode(raw);
      if (bytes.length == 32) return bytes;
    } on FormatException {
      // An invalid stored key must never be replaced by a fresh key.
    }
    throw HiveEncryptionRecoveryException(
      'Invalid stored Hive key',
      kind: HiveStorageFailureKind.keyUnavailable,
    );
  }

  @override
  Future<void> writeKey(List<int> key) async {
    if (key.length != 32) {
      throw ArgumentError.value(key.length, 'key.length', 'Expected 32 bytes');
    }
    await _storage.write(key: _keyName, value: base64Encode(key));
  }
}

/// In-memory [HiveKeyStore] for unit tests without platform channels.
class InMemoryHiveKeyStore implements HiveKeyStore {
  InMemoryHiveKeyStore([List<int>? initialKey]) : _key = initialKey;

  List<int>? _key;

  @override
  Future<List<int>?> readKey() async =>
      _key == null ? null : List<int>.from(_key!);

  @override
  Future<void> writeKey(List<int> key) async {
    _key = List<int>.from(key);
  }
}
