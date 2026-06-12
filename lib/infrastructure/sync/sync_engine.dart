import 'dart:async';

import '../local_db/scoring_event_store.dart';
import 'remote_sync_api.dart';
import 'sync_status.dart';

/// Drains the local event outbox to the backend.
///
/// Design goals (from the spec's offline/reliability requirements):
/// * never lose scoring events — events live in the durable store and are only
///   marked synced once the server acknowledges them;
/// * never create duplicates — events carry a `clientEventId` and the server
///   deduplicates, so retries are safe;
/// * survive poor connectivity — batches are retried with attempt counts and an
///   exponential backoff between automatic runs;
/// * surface progress — a [status] stream powers the scorer's sync indicator.
class SyncEngine {
  SyncEngine({
    required ScoringEventStore store,
    required RemoteSyncApi api,
    this.batchSize = 100,
    this.maxAttempts = 5,
    this.minInterval = const Duration(seconds: 5),
    this.maxInterval = const Duration(minutes: 5),
  })  : _store = store,
        _api = api;

  final ScoringEventStore _store;
  final RemoteSyncApi _api;

  /// Maximum events pushed per request.
  final int batchSize;

  /// After this many failed attempts an event stops being retried automatically.
  final int maxAttempts;

  /// Backoff bounds for the automatic scheduler.
  final Duration minInterval;
  final Duration maxInterval;

  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();
  SyncStatus _status = const SyncStatus();
  bool _running = false;
  Timer? _timer;
  Duration _backoff = Duration.zero;
  StreamSubscription<bool>? _connectivitySub;

  /// Latest sync status, updated as work proceeds.
  Stream<SyncStatus> get status => _statusController.stream;
  SyncStatus get currentStatus => _status;

  void _emit(SyncStatus next) {
    _status = next;
    if (!_statusController.isClosed) _statusController.add(next);
  }

  /// Pushes one batch of pending events. Safe to call concurrently — overlapping
  /// calls return [SyncRunResult.skipped]. Marks events synced/failed based on
  /// the server's per-event acknowledgement.
  Future<SyncRunResult> syncOnce() async {
    if (_running) return const SyncRunResult.skipped();
    _running = true;
    _emit(_status.copyWith(isSyncing: true, lastError: null));

    try {
      final pending =
          await _store.pendingEvents(limit: batchSize, maxAttempts: maxAttempts);
      if (pending.isEmpty) {
        await _refreshCounts(isSyncing: false);
        return const SyncRunResult(attempted: 0, succeeded: 0, failed: 0);
      }

      await _store.markSyncing(pending.map((e) => e.clientEventId));

      final dtos = pending
          .map((e) => SyncEventDto(
                clientEventId: e.clientEventId,
                matchId: e.matchId,
                sequence: e.sequence,
                eventType: e.eventType,
                payload: e.payload,
                createdAt: e.createdAt,
              ))
          .toList();

      try {
        final result = await _api.pushEvents(dtos);

        final accepted = result.acceptedClientEventIds;
        await _store.markSynced(accepted);

        var failed = 0;
        for (final e in pending) {
          if (accepted.contains(e.clientEventId)) continue;
          final reason =
              result.rejected[e.clientEventId] ?? 'Not acknowledged by server';
          await _store.markFailed(e.clientEventId, reason);
          failed++;
        }

        await _refreshCounts(isSyncing: false);
        return SyncRunResult(
          attempted: pending.length,
          succeeded: accepted.length,
          failed: failed,
        );
      } on RemoteSyncPermanentException catch (e) {
        // Permanent failure for the whole batch: record and stop retrying once
        // attempts are exhausted.
        await _store.markFailedBatch(
          pending.map((p) => p.clientEventId),
          e.message,
        );
        await _refreshCounts(isSyncing: false, error: e.message);
        return SyncRunResult(
          attempted: pending.length,
          succeeded: 0,
          failed: pending.length,
          error: e.message,
        );
      } catch (e) {
        // Transient/network error: mark failed (will be retried) and report.
        await _store.markFailedBatch(
          pending.map((p) => p.clientEventId),
          e.toString(),
        );
        await _refreshCounts(isSyncing: false, error: e.toString());
        return SyncRunResult(
          attempted: pending.length,
          succeeded: 0,
          failed: pending.length,
          error: e.toString(),
        );
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _refreshCounts({
    required bool isSyncing,
    String? error,
    bool clearError = false,
  }) async {
    final pendingCount = await _store.pendingCount();
    final lastSyncedAt = await _store.lastSyncedAt();
    _emit(SyncStatus(
      isSyncing: isSyncing,
      pendingCount: pendingCount,
      lastSyncedAt: lastSyncedAt,
      lastError: clearError ? null : (error ?? _status.lastError),
    ));
  }

  /// Starts automatic syncing: drains the queue, then schedules the next run.
  /// When work remains or fails, backs off exponentially up to [maxInterval];
  /// resets to [minInterval] after a clean drain.
  void start() {
    // Recover any events left mid-flight by a previous crash, then begin.
    _store.resetInFlight().whenComplete(_scheduleImmediate);
  }

  void _scheduleImmediate() {
    _timer?.cancel();
    _timer = Timer(Duration.zero, _tick);
  }

  Future<void> _tick() async {
    final result = await syncOnce();
    final pending = _status.pendingCount;

    if (result.isComplete && pending == 0) {
      _backoff = Duration.zero; // idle: wait a base interval
      _timer = Timer(minInterval, _tick);
      return;
    }

    // More to do or something failed -> back off.
    _backoff = _backoff == Duration.zero
        ? minInterval
        : Duration(
            milliseconds:
                (_backoff.inMilliseconds * 2).clamp(0, maxInterval.inMilliseconds),
          );
    _timer = Timer(_backoff, _tick);
  }

  /// Wires connectivity changes so that regaining the network triggers a sync.
  void bindConnectivity(Stream<bool> onlineChanges) {
    _connectivitySub?.cancel();
    _connectivitySub = onlineChanges.listen((online) {
      if (online) {
        _backoff = Duration.zero;
        _scheduleImmediate();
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() async {
    stop();
    await _connectivitySub?.cancel();
    await _statusController.close();
  }
}
