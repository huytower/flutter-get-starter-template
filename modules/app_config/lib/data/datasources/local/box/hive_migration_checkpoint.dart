/// Persistent boundaries for the separate QA entry point; production has no observer.
enum HiveMigrationCheckpoint {
  beforeKey,
  copyingRecord,
  replacementFlushed,
  beforeCommit,
  committed,
  originalRenamed,
  replacementRenamed,
  beforeCleanup,
  done,
}
