import 'dart:convert';
import 'dart:io';

import 'hive_encryption_recovery_exception.dart';
import 'hive_storage_failure_kind.dart';

/// Persists the group commit marker with the same write/flush/rename protocol.
class HiveMigrationJournal {
  HiveMigrationJournal(this._file, this._allowed);
  final File _file;
  final List<String> _allowed;

  Map<String, dynamic>? read() {
    if (!_file.existsSync()) return null;
    final decoded = jsonDecode(_file.readAsStringSync());
    if (decoded is! Map<String, dynamic> ||
        (decoded['version'] != null && decoded['version'] != 1) ||
        !['preparing', 'committed', 'done'].contains(decoded['status']) ||
        decoded['boxes'] is! List ||
        (decoded['boxes'] as List).isEmpty ||
        !(decoded['boxes'] as List).every(_allowed.contains)) {
      throw HiveEncryptionRecoveryException(
        'Invalid Hive migration state',
        kind: HiveStorageFailureKind.inconsistentState,
      );
    }
    return decoded;
  }

  void write(String status, List<String> boxes) {
    final next = File('${_file.path}.next');
    next.writeAsStringSync(
      jsonEncode({'version': 1, 'status': status, 'boxes': boxes}),
      flush: true,
    );
    next.renameSync(_file.path);
  }
}
