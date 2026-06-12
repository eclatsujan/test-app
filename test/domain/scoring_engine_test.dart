import 'package:cricket_scorer/domain/cricket/cricket.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  MatchDriver freshInnings({int overs = 2, int players = 11}) {
    final d = MatchDriver(overs: overs, players: players);
    d.startInnings(
      number: 1,
      battingTeamId: 'A',
      bowlingTeamId: 'B',
      striker: 'a1',
      nonStriker: 'a2',
      bowler: 'b1',
    );
    return d;
  }

  group('InningsStarted', () {
    test('sets up batters, bowler and opening partnership', () {
      final d = freshInnings();
      final i = d.innings;
      expect(i.status, InningsStatus.inProgress);
      expect(i.strikerId, 'a1');
      expect(i.nonStrikerId, 'a2');
      expect(i.currentBowlerId, 'b1');
      expect(i.batters['a1']!.battingPosition, 1);
      expect(i.batters['a2']!.battingPosition, 2);
      expect(i.partnerships.single.isUnbeaten, isTrue);
      expect(d.state.status, MatchStatus.inProgress);
    });

    test('rejects identical striker and non-striker', () {
      final d = MatchDriver();
      expect(
        () => d.startInnings(
          number: 1,
          battingTeamId: 'A',
          bowlingTeamId: 'B',
          striker: 'a1',
          nonStriker: 'a1',
          bowler: 'b1',
        ),
        throwsA(isA<ScoringException>()),
      );
    });
  });

  group('Runs and strike rotation', () {
    test('odd runs rotate the strike', () {
      final d = freshInnings();
      d.ball(runs: 1);
      expect(d.innings.totalRuns, 1);
      expect(d.innings.strikerId, 'a2');
      expect(d.innings.nonStrikerId, 'a1');
      expect(d.innings.batters['a1']!.runs, 1);
      expect(d.innings.batters['a1']!.balls, 1);
    });

    test('even runs keep the strike', () {
      final d = freshInnings();
      d.ball(runs: 2);
      expect(d.innings.strikerId, 'a1');
      expect(d.innings.batters['a1']!.runs, 2);
    });

    test('four and six update boundary counts', () {
      final d = freshInnings();
      d.ball(runs: 4);
      d.ball(runs: 6);
      final a1 = d.innings.batters['a1']!;
      expect(a1.runs, 10);
      expect(a1.fours, 1);
      expect(a1.sixes, 1);
      expect(a1.balls, 2);
    });
  });

  group('Over completion', () {
    test('six legal balls complete the over and rotate strike', () {
      final d = freshInnings();
      for (var n = 0; n < 6; n++) {
        d.ball();
      }
      expect(d.innings.legalBalls, 6);
      expect(d.innings.oversString, '1.0');
      // All dots: only the end-of-over swap applies.
      expect(d.innings.strikerId, 'a2');
      expect(d.innings.nonStrikerId, 'a1');
    });

    test('a wicket-maiden over is credited as a maiden', () {
      final d = freshInnings();
      for (var n = 0; n < 6; n++) {
        d.ball();
      }
      expect(d.innings.bowlers['b1']!.maidens, 1);
      expect(d.innings.bowlers['b1']!.dots, 6);
    });

    test('an over with runs is not a maiden', () {
      final d = freshInnings();
      d.ball(runs: 1);
      for (var n = 0; n < 5; n++) {
        d.ball();
      }
      expect(d.innings.bowlers['b1']!.maidens, 0);
    });
  });

  group('Extras', () {
    test('wide: not a legal ball, charged to bowler, no ball faced', () {
      final d = freshInnings();
      d.ball(extras: 1, extra: ExtraType.wide);
      final i = d.innings;
      expect(i.legalBalls, 0);
      expect(i.totalRuns, 1);
      expect(i.wides, 1);
      expect(i.batters['a1']!.balls, 0);
      expect(i.bowlers['b1']!.runsConceded, 1);
      expect(i.bowlers['b1']!.wides, 1);
      expect(i.strikerId, 'a1');
    });

    test('no-ball: not legal, charged to bowler, ball is faced', () {
      final d = freshInnings();
      d.ball(runs: 2, extras: 1, extra: ExtraType.noBall);
      final i = d.innings;
      expect(i.legalBalls, 0);
      expect(i.totalRuns, 3);
      expect(i.noBalls, 1);
      expect(i.batters['a1']!.runs, 2);
      expect(i.batters['a1']!.balls, 1);
      expect(i.bowlers['b1']!.runsConceded, 3);
      // 2 runs off bat -> even -> no rotation.
      expect(i.strikerId, 'a1');
    });

    test('bye: legal ball, not charged to bowler, rotates on odd', () {
      final d = freshInnings();
      d.ball(extras: 1, extra: ExtraType.bye);
      final i = d.innings;
      expect(i.legalBalls, 1);
      expect(i.totalRuns, 1);
      expect(i.byes, 1);
      expect(i.batters['a1']!.balls, 1);
      expect(i.batters['a1']!.runs, 0);
      expect(i.bowlers['b1']!.runsConceded, 0);
      expect(i.strikerId, 'a2');
    });

    test('leg-bye: legal ball, not charged to bowler', () {
      final d = freshInnings();
      d.ball(extras: 2, extra: ExtraType.legBye);
      final i = d.innings;
      expect(i.legalBalls, 1);
      expect(i.legByes, 2);
      expect(i.bowlers['b1']!.runsConceded, 0);
      expect(i.strikerId, 'a1');
    });

    test('penalty runs add to total but not to bowler or over', () {
      final d = freshInnings();
      d.ball(extras: 5, extra: ExtraType.penalty);
      final i = d.innings;
      expect(i.totalRuns, 5);
      expect(i.penalties, 5);
      expect(i.legalBalls, 1); // penalty applied on a legal delivery
      expect(i.bowlers['b1']!.runsConceded, 0);
    });
  });

  group('Wickets', () {
    test('bowled credits the bowler and vacates the striker end', () {
      final d = freshInnings();
      d.ball(wicket: WicketType.bowled);
      final i = d.innings;
      expect(i.wickets, 1);
      expect(i.bowlers['b1']!.wickets, 1);
      expect(i.batters['a1']!.isOut, isTrue);
      expect(i.batters['a1']!.dismissalType, WicketType.bowled);
      expect(i.strikerId, isNull);
      expect(i.nonStrikerId, 'a2');
      expect(i.fallOfWickets.single.wicketNumber, 1);
      expect(i.partnerships.last.isUnbeaten, isFalse);
    });

    test('new batter fills the vacated end and a new partnership opens', () {
      final d = freshInnings();
      d.ball(wicket: WicketType.bowled);
      d.newBatter('a3');
      final i = d.innings;
      expect(i.strikerId, 'a3');
      expect(i.nonStrikerId, 'a2');
      expect(i.batters['a3']!.battingPosition, 3);
      expect(i.currentPartnership, isNotNull);
      expect(i.currentPartnership!.batterAId, 'a3');
    });

    test('run-out does not credit the bowler', () {
      final d = freshInnings();
      d.ball(wicket: WicketType.runOut, dismissed: 'a2');
      final i = d.innings;
      expect(i.wickets, 1);
      expect(i.bowlers['b1']!.wickets, 0);
      expect(i.batters['a2']!.isOut, isTrue);
      // Non-striker dismissed -> non-striker end vacated, striker stays.
      expect(i.strikerId, 'a1');
      expect(i.nonStrikerId, isNull);
    });

    test('caught dismissal records the fielder', () {
      final d = freshInnings();
      d.ball(wicket: WicketType.caught, fielder: 'b5');
      final a1 = d.innings.batters['a1']!;
      expect(a1.dismissalType, WicketType.caught);
      expect(a1.fielderId, 'b5');
      expect(a1.dismissedByBowlerId, 'b1');
    });
  });

  group('Innings end conditions', () {
    test('all out ends the innings', () {
      final d = freshInnings(players: 2); // maxWickets = 1
      d.ball(wicket: WicketType.bowled);
      expect(d.innings.status, InningsStatus.completed);
      expect(d.innings.endReason, InningsEndReason.allOut);
      expect(d.state.status, MatchStatus.inningsBreak);
    });

    test('overs complete ends the innings', () {
      final d = freshInnings(overs: 1);
      for (var n = 0; n < 6; n++) {
        d.ball(runs: 1);
      }
      expect(d.innings.status, InningsStatus.completed);
      expect(d.innings.endReason, InningsEndReason.oversComplete);
    });

    test('reaching the target ends the chase', () {
      final d = MatchDriver(overs: 2, players: 11);
      d.startInnings(
        number: 2,
        battingTeamId: 'B',
        bowlingTeamId: 'A',
        striker: 'b1',
        nonStriker: 'b2',
        bowler: 'a1',
        target: 5,
      );
      d.ball(runs: 4);
      expect(d.innings.status, InningsStatus.inProgress);
      d.ball(runs: 1);
      expect(d.innings.status, InningsStatus.completed);
      expect(d.innings.endReason, InningsEndReason.targetReached);
    });
  });

  group('Match result', () {
    test('chasing team wins by wickets', () {
      final d = MatchDriver(overs: 2, players: 11);
      d.startInnings(
        number: 1,
        battingTeamId: 'A',
        bowlingTeamId: 'B',
        striker: 'a1',
        nonStriker: 'a2',
        bowler: 'b1',
      );
      d.ball(runs: 4);
      d.endInnings(InningsEndReason.declared);

      d.startInnings(
        number: 2,
        battingTeamId: 'B',
        bowlingTeamId: 'A',
        striker: 'b1',
        nonStriker: 'b2',
        bowler: 'a1',
      ); // target auto = 5
      expect(d.innings.targetRuns, 5);
      d.ball(runs: 4);
      d.ball(runs: 1);

      expect(d.state.status, MatchStatus.completed);
      expect(d.state.winnerTeamId, 'B');
      expect(d.state.resultSummary, 'Bravo won by 10 wickets');
    });

    test('defending team wins by runs', () {
      final d = MatchDriver(overs: 2, players: 2); // maxWickets = 1
      d.startInnings(
        number: 1,
        battingTeamId: 'A',
        bowlingTeamId: 'B',
        striker: 'a1',
        nonStriker: 'a2',
        bowler: 'b1',
      );
      d.ball(runs: 6);
      d.ball(runs: 4);
      d.endInnings(InningsEndReason.declared); // A = 10

      d.startInnings(
        number: 2,
        battingTeamId: 'B',
        bowlingTeamId: 'A',
        striker: 'b1',
        nonStriker: 'b2',
        bowler: 'a1',
      ); // target = 11
      d.ball(runs: 4);
      d.ball(wicket: WicketType.bowled); // all out, B = 4

      expect(d.state.status, MatchStatus.completed);
      expect(d.state.winnerTeamId, 'A');
      expect(d.state.resultSummary, 'Alpha won by 6 runs');
    });

    test('tie when scores are level', () {
      final d = MatchDriver(overs: 2, players: 2);
      d.startInnings(
        number: 1,
        battingTeamId: 'A',
        bowlingTeamId: 'B',
        striker: 'a1',
        nonStriker: 'a2',
        bowler: 'b1',
      );
      d.ball(runs: 4);
      d.endInnings(InningsEndReason.declared); // A = 4, target = 5

      d.startInnings(
        number: 2,
        battingTeamId: 'B',
        bowlingTeamId: 'A',
        striker: 'b1',
        nonStriker: 'b2',
        bowler: 'a1',
      );
      d.ball(runs: 4);
      d.ball(wicket: WicketType.bowled); // all out, B = 4 == A

      expect(d.state.status, MatchStatus.completed);
      expect(d.state.isTie, isTrue);
      expect(d.state.resultSummary, 'Match tied');
    });
  });

  group('Validation', () {
    test('cannot record a delivery before an innings starts', () {
      final d = MatchDriver();
      expect(() => d.ball(runs: 1), throwsA(isA<ScoringException>()));
    });

    test('negative runs are rejected', () {
      final d = freshInnings();
      expect(() => d.ball(runs: -1), throwsA(isA<ScoringException>()));
    });
  });

  group('Undo via replay (event sourcing)', () {
    test('dropping the last event reverts the state', () {
      final d = freshInnings();
      d.ball(runs: 4);
      d.ball(runs: 1);
      d.ball(wicket: WicketType.bowled);
      expect(d.innings.wickets, 1);

      // Rebuild from initial state minus the last event = undo.
      const engine = ScoringEngine();
      final initial = MatchState(
        matchId: 'm1',
        teamAId: 'A',
        teamBId: 'B',
        oversPerInnings: 2,
        playersPerSide: 11,
      );
      final undone = engine.replay(
        initial,
        d.log.sublist(0, d.log.length - 1),
      );
      expect(undone.currentInnings!.wickets, 0);
      expect(undone.currentInnings!.totalRuns, 5);
      expect(undone.currentInnings!.strikerId, 'a2');
    });

    test('full replay is deterministic', () {
      final d = freshInnings();
      d.ball(runs: 1);
      d.ball(runs: 4);
      d.ball(extras: 1, extra: ExtraType.wide);
      d.ball(wicket: WicketType.bowled);

      const engine = ScoringEngine();
      final initial = MatchState(
        matchId: 'm1',
        teamAId: 'A',
        teamBId: 'B',
        oversPerInnings: 2,
        playersPerSide: 11,
      );
      final replayed = engine.replay(initial, d.log);
      expect(replayed.currentInnings!.totalRuns, d.innings.totalRuns);
      expect(replayed.currentInnings!.wickets, d.innings.wickets);
      expect(replayed.currentInnings!.legalBalls, d.innings.legalBalls);
    });
  });
}
