import 'package:cricket_scorer/domain/cricket/cricket.dart';
import 'package:cricket_scorer/infrastructure/local_db/local_database.dart';
import 'package:cricket_scorer/infrastructure/local_db/local_sync_status.dart';
import 'package:cricket_scorer/infrastructure/local_db/scoring_event_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDatabase local;
  late ScoringEventStore store;

  setUp(() {
    local = LocalDatabase.memory();
    store = ScoringEventStore(local);
  });

  tearDown(() async {
    await store.dispose();
    local.close();
  });

  InningsStarted innings(String id) => InningsStarted(
        clientEventId: id,
        inningsNumber: 1,
        battingTeamId: 'A',
        bowlingTeamId: 'B',
        strikerId: 'a1',
        nonStrikerId: 'a2',
        openingBowlerId: 'b1',
      );

  DeliveryRecorded delivery(String id, {int runs = 0}) =>
      DeliveryRecorded(clientEventId: id, runsOffBat: runs);

  group('append & dedup', () {
    test('appends events with increasing sequence', () async {
      final r0 = await store.append('m1', innings('e0'));
      final r1 = await store.append('m1', delivery('e1', runs: 4));
      expect(r0.inserted, isTrue);
      expect(r0.sequence, 0);
      expect(r1.inserted, isTrue);
      expect(r1.sequence, 1);
    });

    test('duplicate clientEventId is ignored (idempotent append)', () async {
      final first = await store.append('m1', delivery('dup', runs: 4));
      final second = await store.append('m1', delivery('dup', runs: 4));
      expect(first.inserted, isTrue);
      expect(second.inserted, isFalse);

      final rows = await store.storedEventsForMatch('m1');
      expect(rows.length, 1);
    });

    test('sequences are independent per match', () async {
      await store.append('m1', innings('a'));
      await store.append('m2', innings('b'));
      final r = await store.append('m2', delivery('c', runs: 1));
      expect(r.sequence, 1);
    });
  });

  group('rebuild (event replay)', () {
    test('rebuilds the same state the engine would produce', () async {
      await store.append('m1', innings('e0'));
      await store.append('m1', delivery('e1', runs: 4));
      await store.append('m1', delivery('e2', runs: 1));
      await store.append('m1', delivery('e3', runs: 6));

      const initial = MatchState(
        matchId: 'm1',
        teamAId: 'A',
        teamBId: 'B',
        oversPerInnings: 2,
        playersPerSide: 11,
      );
      final state = await store.rebuild(initial);
      final i = state.currentInnings!;
      expect(i.totalRuns, 11);
      expect(i.legalBalls, 3);
      // 4 (no swap) , 1 (swap to a2), 6 (no swap) -> striker a2
      expect(i.strikerId, 'a2');
    });

    test('crash recovery: a new store over the same db rebuilds state',
        () async {
      await store.append('m1', innings('e0'));
      await store.append('m1', delivery('e1', runs: 2));

      // Simulate restart: a brand-new store instance over the same database.
      final recovered = ScoringEventStore(local);
      const initial = MatchState(
        matchId: 'm1',
        teamAId: 'A',
        teamBId: 'B',
        oversPerInnings: 2,
        playersPerSide: 11,
      );
      final state = await recovered.rebuild(initial);
      expect(state.currentInnings!.totalRuns, 2);
      await recovered.dispose();
    });
  });

  group('sync state transitions', () {
    test('new events are pending', () async {
      await store.append('m1', delivery('e1', runs: 1));
      expect(await store.pendingCount(), 1);
      final pending = await store.pendingEvents();
      expect(pending.single.syncStatus, LocalSyncStatus.pending);
    });

    test('markSynced clears them from the pending set', () async {
      await store.append('m1', delivery('e1', runs: 1));
      await store.append('m1', delivery('e2', runs: 1));
      await store.markSynced(['e1', 'e2']);
      expect(await store.pendingCount(), 0);
      expect(await store.lastSyncedAt(), isNotNull);
    });

    test('markFailed increments attempts and excludes after maxAttempts',
        () async {
      await store.append('m1', delivery('e1', runs: 1));
      await store.markFailed('e1', 'boom');
      await store.markFailed('e1', 'boom');

      final stillPending = await store.pendingEvents(maxAttempts: 5);
      expect(stillPending.single.syncAttempts, 2);
      expect(stillPending.single.lastError, 'boom');

      final exhausted = await store.pendingEvents(maxAttempts: 2);
      expect(exhausted, isEmpty);
    });

    test('resetInFlight returns stuck syncing events to pending', () async {
      await store.append('m1', delivery('e1', runs: 1));
      await store.markSyncing(['e1']);
      expect(await store.pendingEvents(), isEmpty); // syncing excluded
      await store.resetInFlight();
      expect((await store.pendingEvents()).single.clientEventId, 'e1');
    });
  });
}
