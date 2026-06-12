import 'package:cricket_scorer/domain/cricket/cricket.dart';
import 'package:cricket_scorer/infrastructure/local_db/local_database.dart';
import 'package:cricket_scorer/infrastructure/local_db/scoring_event_store.dart';
import 'package:cricket_scorer/infrastructure/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_remote_sync_api.dart';

void main() {
  late LocalDatabase local;
  late ScoringEventStore store;
  late FakeRemoteSyncApi api;
  late SyncEngine engine;

  setUp(() {
    local = LocalDatabase.memory();
    store = ScoringEventStore(local);
    api = FakeRemoteSyncApi();
    engine = SyncEngine(store: store, api: api, batchSize: 10, maxAttempts: 3);
  });

  tearDown(() async {
    await engine.dispose();
    await store.dispose();
    local.close();
  });

  DeliveryRecorded delivery(String id, {int runs = 0}) =>
      DeliveryRecorded(clientEventId: id, runsOffBat: runs);

  Future<void> seed(int n) async {
    for (var i = 0; i < n; i++) {
      await store.append('m1', delivery('e$i', runs: 1));
    }
  }

  test('syncOnce pushes all pending events and marks them synced', () async {
    await seed(3);
    final result = await engine.syncOnce();

    expect(result.attempted, 3);
    expect(result.succeeded, 3);
    expect(result.failed, 0);
    expect(result.isComplete, isTrue);
    expect(await store.pendingCount(), 0);
    expect(api.serverStored, {'e0', 'e1', 'e2'});
  });

  test('returns skipped when nothing is pending', () async {
    final result = await engine.syncOnce();
    expect(result.attempted, 0);
    expect(result.isComplete, isTrue);
  });

  test('transient failure marks events failed, then a retry succeeds',
      () async {
    await seed(2);
    api.throwTransientUntil = 1; // first push throws

    final first = await engine.syncOnce();
    expect(first.failed, 2);
    expect(first.error, isNotNull);
    expect(await store.pendingCount(), 2); // still pending (failed -> retryable)

    final second = await engine.syncOnce();
    expect(second.succeeded, 2);
    expect(await store.pendingCount(), 0);
  });

  test('retry after a lost ack does not create server duplicates', () async {
    await seed(2);
    // Server stores the ids but the client never receives the ack.
    api
      ..throwTransientUntil = 1
      ..storeBeforeTransientThrow = true;

    await engine.syncOnce(); // ids stored server-side, client sees failure
    expect(api.serverStored, {'e0', 'e1'});

    await engine.syncOnce(); // resend same ids; server dedups
    // Pushed across two batches but stored exactly once each.
    expect(api.serverStored, {'e0', 'e1'});
    expect(api.callCount, 2);
    expect(await store.pendingCount(), 0);
  });

  test('permanently rejected events are reported and stop retrying', () async {
    await seed(2);
    api.rejectIds = {'e1': 'permission denied'};

    final result = await engine.syncOnce();
    expect(result.succeeded, 1); // e0 accepted
    expect(result.failed, 1); // e1 rejected
    expect(await store.pendingCount(), 1);

    // After enough attempts the rejected event is no longer retried.
    await engine.syncOnce();
    await engine.syncOnce();
    final pending = await store.pendingEvents(maxAttempts: 3);
    expect(pending, isEmpty);
  });

  test('permanent batch exception fails the batch and surfaces an error',
      () async {
    await seed(2);
    api.permanentError = 'scorer not assigned to this match';

    final result = await engine.syncOnce();
    expect(result.error, contains('scorer not assigned'));
    expect(result.succeeded, 0);
    expect(engine.currentStatus.lastError, contains('scorer not assigned'));
  });

  test('status stream reflects pending count and sync completion', () async {
    final statuses = <int>[];
    final sub = engine.status.listen((s) => statuses.add(s.pendingCount));

    await seed(2);
    await engine.syncOnce();
    await Future<void>.delayed(Duration.zero);

    expect(engine.currentStatus.pendingCount, 0);
    expect(engine.currentStatus.isFullySynced, isTrue);
    expect(statuses, isNotEmpty);
    await sub.cancel();
  });
}
