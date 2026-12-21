import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';

import 'prj_hive_box.dart';

/// Thrown when an encrypted Hive store cannot be opened safely (for example,
/// the encryption key is missing or OS file protection is locked). Callers must
/// surface a recovery error instead of creating an empty box.
class HiveEncryptionRecoveryException implements Exception {
  HiveEncryptionRecoveryException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'HiveEncryptionRecoveryException: $message';
}

/// Shared box opener used by every reader, writer, and migration.
///
/// Once [configure] is called at boot, all boxes in [PrjHiveBox.encryptedBoxes]
/// are opened with [HiveAesCipher]. If [configure] recorded a recovery failure,
/// [openBox] fails closed by throwing [HiveEncryptionRecoveryException].
abstract final class PrjHiveOpener {
  PrjHiveOpener._();

  static HiveCipher? _cipher;
  static bool _configured = false;
  static HiveEncryptionRecoveryException? _recoveryError;

  static bool get isConfigured => _configured;

  /// Configures the cipher for all encrypted boxes.
  static void configure(List<int> key) {
    if (key.length != 32) {
      _recoveryError = HiveEncryptionRecoveryException(
        'Invalid Hive encryption key length: ${key.length}',
      );
      _cipher = null;
      _configured = true;
      return;
    }
    _cipher = HiveAesCipher(key);
    _recoveryError = null;
    _configured = true;
  }

  /// Marks the opener as failed-closed so no unencrypted fallback box is
  /// created when the key or encrypted store cannot be recovered.
  static void failClosed(HiveEncryptionRecoveryException error) {
    _cipher = null;
    _recoveryError = error;
    _configured = true;
  }

  /// Opens [boxName], applying the configured [HiveAesCipher] whenever
  /// [PrjHiveBox.hasEncryptedBox] is true.
  static Future<Box<T>> openBox<T>(String boxName) async {
    if (PrjHiveBox.hasEncryptedBox(boxName)) {
      if (!_configured) {
        throw HiveEncryptionRecoveryException(
          'Encrypted Hive storage has not completed boot configuration',
        );
      }
      if (_recoveryError != null) {
        throw _recoveryError!;
      }
      if (_cipher != null) {
        return Hive.openBox<T>(
          boxName,
          encryptionCipher: _cipher,
          crashRecovery: false,
        );
      }
    }

    return Hive.openBox<T>(boxName);
  }

  @visibleForTesting
  static void resetForTesting() {
    _cipher = null;
    _recoveryError = null;
    _configured = false;
  }
}
