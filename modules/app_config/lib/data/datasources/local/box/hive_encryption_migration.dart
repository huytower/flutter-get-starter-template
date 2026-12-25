import 'dart:io';

import 'package:hive_ce/hive_ce.dart';

import 'hive_key_store.dart';
import 'hive_migration_checkpoint.dart';
import 'hive_migration_event.dart';
import 'hive_migration_journal.dart';
import 'hive_migration_observer.dart';
import 'hive_record_codec.dart';
import 'hive_storage_failure_kind.dart';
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
    HiveMigrationObserver? observer,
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
      final journal = HiveMigrationJournal(stateFile, boxNames);
      final state = journal.read();
      final status = state?['status'];
      await _checkpoint(observer, HiveMigrationCheckpoint.beforeKey);
      if (status == 'committed' || status == 'done') {
        final key = await keyStore.readKey();
        if (key == null || key.length != 32) {
          throw HiveEncryptionRecoveryException(
            'Missing or invalid key for encrypted Hive storage',
            kind: HiveStorageFailureKind.keyUnavailable,
          );
        }
        final cipher = HiveAesCipher(key);
        final savedBoxes = List<String>.from(state!['boxes'] as List);
        if (status == 'committed') {
          await _checkpoint(observer, HiveMigrationCheckpoint.committed);
          await _finalizeSwaps(directory, savedBoxes, cipher, observer);
          journal.write('done', boxNames);
        } else {
          await _validateEncrypted(directory, savedBoxes, cipher);
        }
        PrjHiveOpener.configure(key);
        await _checkpoint(observer, HiveMigrationCheckpoint.done);
        return;
      }

      await _cleanupTempBoxes(directory, boxNames);
      var key = await keyStore.readKey();
      if (key == null) {
        key = HiveKeyStore.generateKey();
        await keyStore.writeKey(key);
      }
      if (key.length != 32) {
        throw HiveEncryptionRecoveryException(
          'Invalid Hive key length',
          kind: HiveStorageFailureKind.keyUnavailable,
        );
      }
      final cipher = HiveAesCipher(key);
      final existingBoxes = [
        for (final name in boxNames)
          if (_boxFile(directory, name).existsSync()) name,
      ];
      if (existingBoxes.isNotEmpty) {
        journal.write('preparing', existingBoxes);
        for (final name in existingBoxes) {
          await _migrateSingleBox(name, cipher, verifyRecord, observer);
        }
        await _checkpoint(observer, HiveMigrationCheckpoint.beforeCommit);
        journal.write('committed', existingBoxes);
        await _checkpoint(observer, HiveMigrationCheckpoint.committed);
        await _finalizeSwaps(directory, existingBoxes, cipher, observer);
      }
      journal.write('done', boxNames);
      PrjHiveOpener.configure(key);
      await _checkpoint(observer, HiveMigrationCheckpoint.done);
    } catch (error) {
      final failure = HiveEncryptionRecoveryException.from(error);
      PrjHiveOpener.failClosed(failure);
      throw failure;
    }
  }

  static Future<void> _migrateSingleBox(
    String name,
    HiveCipher cipher,
    HiveRecordVerifier? verifyRecord,
    HiveMigrationObserver? observer,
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
          if (observer != null) {
            await _checkpoint(
              observer,
              HiveMigrationCheckpoint.copyingRecord,
              name,
            );
          }
        }
        await target.flush();
      } finally {
        await target.close();
      }
      await _checkpoint(
        observer,
        HiveMigrationCheckpoint.replacementFlushed,
        name,
      );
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
    HiveMigrationObserver? observer,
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
          await _checkpoint(
            observer,
            HiveMigrationCheckpoint.originalRenamed,
            name,
          );
        }
        await tmpFile.rename(liveFile.path);
        await _checkpoint(
          observer,
          HiveMigrationCheckpoint.replacementRenamed,
          name,
        );
      }
    }
    await _validateEncrypted(directory, names, cipher);
    await _checkpoint(observer, HiveMigrationCheckpoint.beforeCleanup);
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
          kind: HiveStorageFailureKind.inconsistentState,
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

  static Future<void> _checkpoint(
    HiveMigrationObserver? observer,
    HiveMigrationCheckpoint point, [
    String? boxName,
  ]) async {
    if (observer != null) {
      await observer(HiveMigrationEvent(point, boxName: boxName));
    }
  }
}
