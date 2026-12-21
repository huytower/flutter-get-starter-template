import 'dart:convert';
import 'dart:io';

import 'package:hive_ce/hive_ce.dart';

import 'hive_key_store.dart';
import 'hive_record_codec.dart';
import 'prj_hive_box.dart';
import 'prj_hive_opener.dart';

/// An additional business check; full adapter serialization is always compared.
typedef HiveRecordVerifier =
    bool Function(String boxName, dynamic key, dynamic source, dynamic target);

/// Runs before normal box readers, writers, ownership changes and sync start.
/// Originals remain authoritative until every encrypted copy is verified and
/// the committed marker is atomically installed. Recovery then finishes forward.
abstract final class HiveEncryptionMigration {
  static const String stateFileName = 'hive_encryption_state.json';
  static const String _tmpSuffix = '__enc_tmp';
  static const String _bakSuffix = '.plain.bak';

  static Future<void> ensureMigrated({
    required Directory directory,
    required HiveKeyStore keyStore,
    List<String> boxNames = PrjHiveBox.encryptedBoxes,
    HiveRecordVerifier? verifyRecord,
  }) async {
    PrjHiveOpener.failClosed(
      HiveEncryptionRecoveryException('Hive migration is not complete'),
    );
    final stateFile = File(
      '${directory.path}${Platform.pathSeparator}$stateFileName',
    );
    try {
      if (boxNames.any(Hive.isBoxOpen)) {
        throw HiveEncryptionRecoveryException(
          'Migration must run before normal Hive boxes are opened',
        );
      }
      final state = _readState(stateFile, boxNames);
      final status = state?['status'];
      if (status == 'committed' || status == 'done') {
        final key = await keyStore.readKey();
        if (key == null || key.length != 32) {
          throw HiveEncryptionRecoveryException(
            'Missing or invalid key for encrypted Hive storage',
          );
        }
        final cipher = HiveAesCipher(key);
        final savedBoxes = List<String>.from(state!['boxes'] as List);
        if (status == 'committed') {
          await _finalizeSwaps(directory, savedBoxes, cipher);
          _writeState(stateFile, 'done', boxNames);
        } else {
          await _validateEncrypted(directory, savedBoxes, cipher);
        }
        PrjHiveOpener.configure(key);
        return;
      }

      await _cleanupTempBoxes(directory, boxNames);
      var key = await keyStore.readKey();
      if (key == null) {
        key = HiveKeyStore.generateKey();
        await keyStore.writeKey(key);
      }
      if (key.length != 32) {
        throw HiveEncryptionRecoveryException('Invalid Hive key length');
      }
      final cipher = HiveAesCipher(key);
      final existingBoxes = [
        for (final name in boxNames)
          if (_boxFile(directory, name).existsSync()) name,
      ];
      if (existingBoxes.isNotEmpty) {
        _writeState(stateFile, 'preparing', existingBoxes);
        for (final name in existingBoxes) {
          await _migrateSingleBox(name, cipher, verifyRecord);
        }
        _writeState(stateFile, 'committed', existingBoxes);
        await _finalizeSwaps(directory, existingBoxes, cipher);
      }
      _writeState(stateFile, 'done', boxNames);
      PrjHiveOpener.configure(key);
    } catch (error) {
      final failure = error is HiveEncryptionRecoveryException
          ? error
          : HiveEncryptionRecoveryException('Hive migration failed', error);
      PrjHiveOpener.failClosed(failure);
      throw failure;
    }
  }

  static Future<void> _migrateSingleBox(
    String name,
    HiveCipher cipher,
    HiveRecordVerifier? verifyRecord,
  ) async {
    final tmpName = '$name$_tmpSuffix';
    if (Hive.isBoxOpen(name)) await Hive.box<dynamic>(name).close();
    // Disable Hive's automatic frame recovery: an unreadable legacy file must
    // remain untouched, including when an encrypted file has lost its marker.
    final source = await Hive.openBox<dynamic>(name, crashRecovery: false);
    try {
      final snapshots = {
        for (final key in source.keys)
          key: HiveRecordCodec.encode(source.get(key)),
      };
      final target = await Hive.openBox<dynamic>(
        tmpName,
        encryptionCipher: cipher,
        crashRecovery: false,
      );
      try {
        for (final entry in snapshots.entries) {
          await target.put(entry.key, HiveRecordCodec.decode(entry.value));
        }
        await target.flush();
      } finally {
        await target.close();
      }
      final reopened = await Hive.openBox<dynamic>(
        tmpName,
        encryptionCipher: cipher,
        crashRecovery: false,
      );
      try {
        if (reopened.length != snapshots.length) {
          throw HiveEncryptionRecoveryException(
            'Record count changed in $name',
          );
        }
        for (final entry in snapshots.entries) {
          final actual = reopened.get(entry.key);
          if (!reopened.containsKey(entry.key) ||
              !HiveRecordCodec.matches(entry.value, actual) ||
              (verifyRecord != null &&
                  !verifyRecord(
                    name,
                    entry.key,
                    source.get(entry.key),
                    actual,
                  ))) {
            throw HiveEncryptionRecoveryException('Record changed in $name');
          }
        }
      } finally {
        await reopened.close();
      }
    } finally {
      await source.close();
    }
  }

  static Future<void> _validateEncrypted(
    Directory directory,
    List<String> names,
    HiveCipher cipher, {
    bool hasPendingSwaps = false,
  }) async {
    for (final name in names) {
      final tmpName = '$name$_tmpSuffix';
      final candidate =
          hasPendingSwaps && _boxFile(directory, tmpName).existsSync()
          ? tmpName
          : name;
      if (!_boxFile(directory, candidate).existsSync()) {
        if (hasPendingSwaps) {
          throw HiveEncryptionRecoveryException(
            'Missing replacement for $name',
          );
        }
        continue; // A new install may not have created this box yet.
      }
      if (Hive.isBoxOpen(candidate)) await Hive.box<dynamic>(candidate).close();
      final box = await Hive.openBox<dynamic>(
        candidate,
        encryptionCipher: cipher,
        crashRecovery: false,
      );
      try {
        box.values.forEach(HiveRecordCodec.encode);
      } finally {
        await box.close();
      }
    }
  }

  static Future<void> _finalizeSwaps(
    Directory directory,
    List<String> names,
    HiveCipher cipher,
  ) async {
    // Check every candidate/key before renaming or removing any original.
    await _validateEncrypted(directory, names, cipher, hasPendingSwaps: true);
    for (final name in names) {
      final tmpFile = _boxFile(directory, '$name$_tmpSuffix');
      final liveFile = _boxFile(directory, name);
      final backup = File('${liveFile.path}$_bakSuffix');
      if (tmpFile.existsSync()) {
        if (liveFile.existsSync()) {
          if (backup.existsSync()) {
            throw HiveEncryptionRecoveryException('Ambiguous files for $name');
          }
          await liveFile.rename(backup.path);
        }
        await tmpFile.rename(liveFile.path);
      }
    }
    await _validateEncrypted(directory, names, cipher);
    for (final name in names) {
      final backup = File('${_boxFile(directory, name).path}$_bakSuffix');
      if (backup.existsSync()) await backup.delete();
      final lock = File(
        '${directory.path}${Platform.pathSeparator}$name$_tmpSuffix.lock',
      );
      if (lock.existsSync()) await lock.delete();
    }
  }

  static Future<void> _cleanupTempBoxes(
    Directory directory,
    List<String> names,
  ) async {
    // An unexpected backup makes the authority ambiguous. Retain every file.
    for (final name in names) {
      if (File('${_boxFile(directory, name).path}$_bakSuffix').existsSync()) {
        throw HiveEncryptionRecoveryException(
          'Uncommitted Hive backup requires recovery',
        );
      }
    }
    for (final name in names) {
      final tmpName = '$name$_tmpSuffix';
      if (Hive.isBoxOpen(tmpName)) await Hive.box<dynamic>(tmpName).close();
      await Hive.deleteBoxFromDisk(tmpName);
    }
  }

  static File _boxFile(Directory directory, String name) =>
      File('${directory.path}${Platform.pathSeparator}$name.hive');

  static Map<String, dynamic>? _readState(File file, List<String> allowed) {
    if (!file.existsSync()) return null;
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is! Map<String, dynamic> ||
        (decoded['version'] != null && decoded['version'] != 1) ||
        !['preparing', 'committed', 'done'].contains(decoded['status']) ||
        decoded['boxes'] is! List ||
        (decoded['boxes'] as List).isEmpty ||
        !(decoded['boxes'] as List).every(allowed.contains)) {
      throw HiveEncryptionRecoveryException('Invalid Hive migration state');
    }
    return decoded;
  }

  static void _writeState(File file, String status, List<String> boxes) {
    final next = File('${file.path}.next');
    next.writeAsStringSync(
      jsonEncode({'version': 1, 'status': status, 'boxes': boxes}),
      flush: true,
    );
    next.renameSync(file.path);
  }
}
