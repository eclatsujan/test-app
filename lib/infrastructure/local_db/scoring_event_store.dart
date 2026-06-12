import 'dart:async';

import 'package:sqlite3/sqlite3.dart';

import '../../domain/cricket/cricket.dart';
import '../sync/scoring_event_codec.dart';
import 'local_database.dart';
import 'local_sync_status.dart';

/// A persisted scoring event row plus its local sync metadata.
class StoredEvent {
  const StoredEvent({
    required this.id,
    required this.clientEventId,
    required this.matchId,
    required this.sequence,
    required this.eventType,
    required this.payload,
    required this.createdAt,
    required this.syncStatus,
    required this.syncAttempts,
    this.lastError,
    this.syncedAt,
  });

  final int id;
  final String clientEventId;
  final String matchId;
  final int sequence;
  final String eventType;
  final String payload;
  final DateTime createdAt;
  final LocalSyncStatus syncStatus;
  final int syncAttempts;
  final String? lastError;
  final DateTime? syncedAt;
}

/// The outcome of appending an event.
class AppendResult {
  const AppendResult({required this.inserted, required this.sequence});

  /// `false` when the event was a duplicate (same `clientEventId`).
  final bool inserted;
  final int sequence;
}

/// Durable, append-only store for scoring events backed by SQLite. This is the
/// offline source of truth; match state is rebuilt by replaying events through
/// the pure-Dart [ScoringEngine].
///
/// Appends are idempotent: a repeated `clientEventId` is ignored, which is what
/// prevents duplicate deliveries after an offline retry.
class ScoringEventStore {
  ScoringEventStore(
    this._local, {
    ScoringEventCodec codec = const ScoringEventCodec(),
    ScoringEngine engine = const ScoringEngine(),
  })  : _codec = codec,
        _engine = engine;

  final LocalDatabase _local;
  final ScoringEventCodec _codec;
  final ScoringEngine _engine;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  Database get _db => _local.db;

  /// Emits whenever the store is mutated, so UI/sync can re-query.
  Stream<void> get changes => _changes.stream;

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Appends [event] for [matchId]. Returns whether it was newly inserted and
  /// the sequence it occupies. Duplicates (by `clientEventId`) are ignored.
  Future<AppendResult> append(String matchId, ScoringEvent event) async {
    final result = _local.transaction(() {
      final nextSeq = _db
          .select(
            'SELECT COALESCE(MAX(sequence), -1) + 1 AS s '
            'FROM scoring_events WHERE match_id = ?;',
            [matchId],
          )
          .first
          .values
          .first as int;

      final createdAt =
          (event.occurredAt ?? DateTime.now()).millisecondsSinceEpoch;

      _db.execute(
        'INSERT OR IGNORE INTO scoring_events '
        '(client_event_id, match_id, sequence, event_type, payload, '
        'created_at, sync_status, sync_attempts) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 0);',
        [
          event.clientEventId,
          matchId,
          nextSeq,
          _codec.typeOf(event),
          _codec.encode(event),
          createdAt,
          LocalSyncStatus.pending.index,
        ],
      );

      final inserted = _db.updatedRows > 0;
      return AppendResult(inserted: inserted, sequence: nextSeq);
    });

    if (result.inserted) _notify();
    return result;
  }

  /// All stored event rows for a match, ordered by sequence.
  Future<List<StoredEvent>> storedEventsForMatch(String matchId) async {
    final rows = _db.select(
      'SELECT * FROM scoring_events WHERE match_id = ? ORDER BY sequence ASC;',
      [matchId],
    );
    return rows.map(_mapRow).toList();
  }

  /// Decoded domain events for a match, ordered by sequence.
  Future<List<ScoringEvent>> eventsForMatch(String matchId) async {
    final rows = _db.select(
      'SELECT payload FROM scoring_events WHERE match_id = ? '
      'ORDER BY sequence ASC;',
      [matchId],
    );
    return rows.map((r) => _codec.decode(r['payload'] as String)).toList();
  }

  /// Rebuilds match state by replaying the stored events over [initial].
  /// Powers crash recovery and scorecard recalculation after corrections.
  Future<MatchState> rebuild(MatchState initial) async {
    final events = await eventsForMatch(initial.matchId);
    return _engine.replay(initial, events);
  }

  // ---------------------------------------------------------------------------
  // Sync outbox
  // ---------------------------------------------------------------------------

  /// Events awaiting sync (pending or previously failed) below [maxAttempts],
  /// ordered oldest-first. [limit] caps the batch size.
  Future<List<StoredEvent>> pendingEvents({
    int limit = 100,
    int maxAttempts = 5,
  }) async {
    final rows = _db.select(
      'SELECT * FROM scoring_events '
      'WHERE sync_status IN (?, ?) AND sync_attempts < ? '
      'ORDER BY sequence ASC, id ASC LIMIT ?;',
      [
        LocalSyncStatus.pending.index,
        LocalSyncStatus.failed.index,
        maxAttempts,
        limit,
      ],
    );
    return rows.map(_mapRow).toList();
  }

  /// Number of events not yet acknowledged by the server.
  Future<int> pendingCount() async {
    final row = _db.select(
      'SELECT COUNT(*) AS c FROM scoring_events WHERE sync_status != ?;',
      [LocalSyncStatus.synced.index],
    ).first;
    return row['c'] as int;
  }

  /// Timestamp of the most recently synced event, if any.
  Future<DateTime?> lastSyncedAt() async {
    final row = _db.select(
      'SELECT MAX(synced_at) AS t FROM scoring_events WHERE synced_at IS NOT NULL;',
    ).first;
    final t = row['t'] as int?;
    return t == null ? null : DateTime.fromMillisecondsSinceEpoch(t);
  }

  /// Marks the given events as in-flight.
  Future<void> markSyncing(Iterable<String> clientEventIds) async {
    _updateStatusByClientIds(clientEventIds, LocalSyncStatus.syncing);
  }

  /// Marks events acknowledged by the server.
  Future<void> markSynced(Iterable<String> clientEventIds) async {
    final ids = clientEventIds.toList();
    if (ids.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final placeholders = List.filled(ids.length, '?').join(',');
    _local.transaction(() {
      _db.execute(
        'UPDATE scoring_events SET sync_status = ?, synced_at = ?, '
        'last_error = NULL WHERE client_event_id IN ($placeholders);',
        [LocalSyncStatus.synced.index, now, ...ids],
      );
    });
    _notify();
  }

  /// Marks a single event failed, incrementing its attempt counter.
  Future<void> markFailed(String clientEventId, String error) async {
    _local.transaction(() {
      _db.execute(
        'UPDATE scoring_events SET sync_status = ?, '
        'sync_attempts = sync_attempts + 1, last_error = ? '
        'WHERE client_event_id = ?;',
        [LocalSyncStatus.failed.index, error, clientEventId],
      );
    });
    _notify();
  }

  /// Marks several events failed in one transaction (e.g. a whole batch on a
  /// network error), incrementing each attempt counter.
  Future<void> markFailedBatch(
    Iterable<String> clientEventIds,
    String error,
  ) async {
    final ids = clientEventIds.toList();
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    _local.transaction(() {
      _db.execute(
        'UPDATE scoring_events SET sync_status = ?, '
        'sync_attempts = sync_attempts + 1, last_error = ? '
        'WHERE client_event_id IN ($placeholders);',
        [LocalSyncStatus.failed.index, error, ...ids],
      );
    });
    _notify();
  }

  /// Resets events left in the `syncing` state (e.g. after an app crash mid-push)
  /// back to `pending` so they are retried. Call on startup.
  Future<void> resetInFlight() async {
    _local.transaction(() {
      _db.execute(
        'UPDATE scoring_events SET sync_status = ? WHERE sync_status = ?;',
        [LocalSyncStatus.pending.index, LocalSyncStatus.syncing.index],
      );
    });
    _notify();
  }

  void _updateStatusByClientIds(
    Iterable<String> clientEventIds,
    LocalSyncStatus status,
  ) {
    final ids = clientEventIds.toList();
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    _local.transaction(() {
      _db.execute(
        'UPDATE scoring_events SET sync_status = ? '
        'WHERE client_event_id IN ($placeholders);',
        [status.index, ...ids],
      );
    });
    _notify();
  }

  StoredEvent _mapRow(Row r) {
    final syncedAt = r['synced_at'] as int?;
    return StoredEvent(
      id: r['id'] as int,
      clientEventId: r['client_event_id'] as String,
      matchId: r['match_id'] as String,
      sequence: r['sequence'] as int,
      eventType: r['event_type'] as String,
      payload: r['payload'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
      syncStatus: LocalSyncStatus.fromIndex(r['sync_status'] as int),
      syncAttempts: r['sync_attempts'] as int,
      lastError: r['last_error'] as String?,
      syncedAt:
          syncedAt == null ? null : DateTime.fromMillisecondsSinceEpoch(syncedAt),
    );
  }

  Future<void> dispose() async {
    await _changes.close();
  }
}
