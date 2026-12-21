class VersionedSyncRecord {
  const VersionedSyncRecord({
    required this.localId,
    required this.data,
    required this.lastModifiedAt,
    this.remoteId,
  });

  final String localId;
  final String? remoteId;
  final Map<String, dynamic> data;
  final DateTime? lastModifiedAt;
}
