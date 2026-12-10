import 'package:cloud_firestore/cloud_firestore.dart';

/// The documents one incremental pull returned, plus the step that records
/// how far it got. Commit only after the documents were merged.
class RemoteChanges {
  const RemoteChanges({required this.docs, required this.commit});

  final List<Map<String, dynamic>> docs;
  final Future<void> Function() commit;

  /// The newest server `syncedAt` among [docs], or null when none has one
  /// (documents written before the field existed, or still pending locally).
  static DateTime? newestSyncedAt(List<Map<String, dynamic>> docs) {
    DateTime? newest;
    for (final doc in docs) {
      final value = doc['syncedAt'];
      if (value is! Timestamp) continue;
      final time = value.toDate();
      if (newest == null || time.isAfter(newest)) newest = time;
    }
    return newest;
  }
}
