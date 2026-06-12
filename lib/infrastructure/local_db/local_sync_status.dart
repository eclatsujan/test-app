/// Local sync state of a persisted event. Stored as its integer index, so the
/// declaration order is part of the on-disk schema — only append new values.
enum LocalSyncStatus {
  /// Saved locally, not yet pushed to the server.
  pending,

  /// Currently being pushed.
  syncing,

  /// Acknowledged by the server.
  synced,

  /// Push failed; eligible for retry.
  failed;

  static LocalSyncStatus fromIndex(int index) =>
      LocalSyncStatus.values[index];
}
