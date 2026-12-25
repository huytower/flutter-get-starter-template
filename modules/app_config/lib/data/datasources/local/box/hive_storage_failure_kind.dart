/// Safe failure categories; never infer corruption from a platform message.
enum HiveStorageFailureKind {
  temporarilyUnavailable,
  noSpace,
  keyUnavailable,
  inconsistentState,
  unreadableData,
  unknown,
}
