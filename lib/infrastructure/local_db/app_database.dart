import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'app_database.g.dart';

/// Local sync state of a persisted event. Stored as its index, so the order
/// here is part of the on-disk schema — only append new values.
enum LocalSyncStatus {
  /// Saved locally, not yet pushed to the server.
  pending,

  /// Currently being pushed.
  syncing,

  /// Acknowledged by the server.
  synced,

  /// Push failed; eligible for retry.
  failed,
}

/// The durable, append-only log of scoring events. This is the offline source
/// of truth: live score, scorecard and stats are all derived by replaying these
/// rows through the pure-Dart `ScoringEngine`.
///
/// [clientEventId] is unique, which makes appends idempotent and prevents
/// duplicate deliveries after a sync retry.
@DataClassName('ScoringEventRow')
@TableIndex(name: 'idx_event_match_seq', columns: {#matchId, #sequence})
@TableIndex(name: 'idx_event_sync_status', columns: {#syncStatus})
class ScoringEvents extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Globally-unique id generated on the device (UUID v4). Deduplicates events.
  TextColumn get clientEventId => text().unique()();

  TextColumn get matchId => text()();

  /// Monotonic ordering of events within a match (0-based).
  IntColumn get sequence => integer()();

  /// Discriminator from `ScoringEventCodec` (e.g. `delivery_recorded`).
  TextColumn get eventType => text()();

  /// JSON-encoded event payload.
  TextColumn get payload => text()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  IntColumn get syncStatus => intEnum<LocalSyncStatus>()
      .withDefault(Constant(LocalSyncStatus.pending.index))();

  IntColumn get syncAttempts => integer().withDefault(const Constant(0))();

  TextColumn get lastError => text().nullable()();

  DateTimeColumn get syncedAt => dateTime().nullable()();
}

/// The local Drift database. Use [AppDatabase.memory] in tests and
/// `openAppDatabase()` (see `database_opener.dart`) on device.
@DriftDatabase(tables: [ScoringEvents])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// In-memory database, primarily for tests.
  AppDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;
}
