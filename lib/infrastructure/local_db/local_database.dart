import 'package:sqlite3/sqlite3.dart';

/// A thin wrapper around a [Database] (the `sqlite3` package) that owns schema
/// creation and migrations for the offline store.
///
/// We use raw SQLite rather than an ORM so the offline layer needs no code
/// generation, stays dependency-light, and keeps the append-only event log
/// simple and fast. On device the native library is provided by
/// `sqlite3_flutter_libs`; on the host (tests) the system SQLite is used.
class LocalDatabase {
  LocalDatabase(this.db) {
    _configure();
    migrate();
  }

  /// In-memory database — primarily for tests.
  factory LocalDatabase.memory() => LocalDatabase(sqlite3.openInMemory());

  /// Opens (or creates) a database file at [path].
  factory LocalDatabase.open(String path) => LocalDatabase(sqlite3.open(path));

  final Database db;

  /// Current schema version. Bump when adding migrations in [migrate].
  static const int schemaVersion = 1;

  void _configure() {
    db.execute('PRAGMA journal_mode = WAL;');
    db.execute('PRAGMA foreign_keys = ON;');
  }

  /// Idempotent migration runner driven by `PRAGMA user_version`.
  void migrate() {
    final current = db.select('PRAGMA user_version;').first.values.first as int;
    if (current >= schemaVersion) return;

    if (current < 1) {
      db.execute('''
        CREATE TABLE IF NOT EXISTS scoring_events (
          id              INTEGER PRIMARY KEY AUTOINCREMENT,
          client_event_id TEXT    NOT NULL UNIQUE,
          match_id        TEXT    NOT NULL,
          sequence        INTEGER NOT NULL,
          event_type      TEXT    NOT NULL,
          payload         TEXT    NOT NULL,
          created_at      INTEGER NOT NULL,
          sync_status     INTEGER NOT NULL DEFAULT 0,
          sync_attempts   INTEGER NOT NULL DEFAULT 0,
          last_error      TEXT,
          synced_at       INTEGER
        );
      ''');
      db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_event_match_seq '
        'ON scoring_events(match_id, sequence);',
      );
      db.execute(
        'CREATE INDEX IF NOT EXISTS idx_event_sync_status '
        'ON scoring_events(sync_status);',
      );
    }

    db.execute('PRAGMA user_version = $schemaVersion;');
  }

  /// Runs [action] inside a transaction, rolling back on error.
  T transaction<T>(T Function() action) {
    db.execute('BEGIN;');
    try {
      final result = action();
      db.execute('COMMIT;');
      return result;
    } catch (_) {
      db.execute('ROLLBACK;');
      rethrow;
    }
  }

  void close() => db.close();
}
