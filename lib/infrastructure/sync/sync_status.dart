/// Immutable snapshot of the sync subsystem, suitable for showing the scorer a
/// sync indicator (pending count, in-flight spinner, last error).
class SyncStatus {
  const SyncStatus({
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.lastError,
  });

  final bool isSyncing;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String? lastError;

  bool get isFullySynced => pendingCount == 0 && !isSyncing;
  bool get hasError => lastError != null;

  SyncStatus copyWith({
    bool? isSyncing,
    int? pendingCount,
    DateTime? lastSyncedAt,
    Object? lastError = _sentinel,
  }) {
    return SyncStatus(
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError:
          identical(lastError, _sentinel) ? this.lastError : lastError as String?,
    );
  }

  static const Object _sentinel = Object();
}

/// Outcome of a single [SyncEngine.syncOnce] run.
class SyncRunResult {
  const SyncRunResult({
    required this.attempted,
    required this.succeeded,
    required this.failed,
    this.error,
    this.skipped = false,
  });

  /// No work was done because a sync was already in progress.
  const SyncRunResult.skipped()
      : attempted = 0,
        succeeded = 0,
        failed = 0,
        error = null,
        skipped = true;

  final int attempted;
  final int succeeded;
  final int failed;
  final String? error;
  final bool skipped;

  bool get isComplete => failed == 0 && error == null;
}
