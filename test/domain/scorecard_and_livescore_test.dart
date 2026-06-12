import 'package:cricket_scorer/domain/cricket/cricket.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('ScoreCalculator (live score)', () {
    test('reports score, run rate and last balls', () {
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
      d.ball(extras: 1, extra: ExtraType.wide);
      d.ball(runs: 1);

      const calc = ScoreCalculator();
      final live = calc.liveScore(d.state)!;
      expect(live.scoreLine, '6/0');
      expect(live.battingTeamName, 'Alpha');
      expect(live.bowlingTeamName, 'Bravo');
      expect(live.legalBalls, 2);
      expect(live.extrasTotal, 1);
      expect(live.lastSixLabels, ['4', '1wd', '1']);
      // 6 runs off 2 legal balls -> RR 18.
      expect(live.runRate, closeTo(18.0, 1e-9));
      expect(live.partnershipRuns, 6);
    });

    test('reports chase context: target, runs to win, required rate', () {
      final d = MatchDriver(overs: 2, players: 11);
      d.startInnings(
        number: 2,
        battingTeamId: 'B',
        bowlingTeamId: 'A',
        striker: 'b1',
        nonStriker: 'b2',
        bowler: 'a1',
        target: 13,
      );
      d.ball(runs: 2);

      const calc = ScoreCalculator();
      final live = calc.liveScore(d.state)!;
      expect(live.isChase, isTrue);
      expect(live.target, 13);
      expect(live.runsToWin, 11);
      expect(live.ballsRemaining, 11); // 12 balls - 1 legal bowled
      expect(live.requiredRunRate, closeTo(11 / (11 / 6.0), 1e-9));
    });
  });

  group('ScorecardBuilder', () {
    test('builds batting and bowling cards with extras and FoW', () {
      final d = MatchDriver(overs: 2, players: 11);
      d.startInnings(
        number: 1,
        battingTeamId: 'A',
        bowlingTeamId: 'B',
        striker: 'a1',
        nonStriker: 'a2',
        bowler: 'b1',
      );
      d.ball(runs: 4); // a1: 4
      d.ball(runs: 1); // a1: 5, strike to a2
      d.ball(extras: 1, extra: ExtraType.legBye); // legal, strike to a1
      d.ball(wicket: WicketType.caught, fielder: 'b5'); // a1 out
      d.newBatter('a3');
      d.ball(runs: 6); // a3: 6

      const builder = ScorecardBuilder();
      final card = builder.build(d.state);
      final inn = card.innings.single;

      expect(inn.battingTeamName, 'Alpha');
      expect(inn.totalRuns, 12);
      expect(inn.wickets, 1);
      expect(inn.legByes, 1);
      expect(inn.extrasTotal, 1);

      final a1 = inn.batting.firstWhere((b) => b.playerId == 'a1');
      expect(a1.runs, 5);
      expect(a1.fours, 1);
      expect(a1.isOut, isTrue);
      expect(a1.dismissalType, WicketType.caught);
      expect(a1.fielderId, 'b5');

      final a3 = inn.batting.firstWhere((b) => b.playerId == 'a3');
      expect(a3.runs, 6);
      expect(a3.isNotOut, isTrue);

      final b1 = inn.bowling.firstWhere((b) => b.playerId == 'b1');
      expect(b1.wickets, 1);
      // legBye is not charged to bowler; 4+1+6 = 11 charged.
      expect(b1.runsConceded, 11);

      expect(inn.fallOfWickets.single.dismissedPlayerId, 'a1');
    });

    test('includes toss and result summaries', () {
      final d = MatchDriver(overs: 1, players: 2);
      d.state = d.state.copyWith(
        tossWinnerTeamId: 'A',
        tossDecision: TossDecision.bat,
      );
      d.startInnings(
        number: 1,
        battingTeamId: 'A',
        bowlingTeamId: 'B',
        striker: 'a1',
        nonStriker: 'a2',
        bowler: 'b1',
      );
      d.ball(runs: 6);
      d.endInnings(InningsEndReason.declared);
      d.startInnings(
        number: 2,
        battingTeamId: 'B',
        bowlingTeamId: 'A',
        striker: 'b1',
        nonStriker: 'b2',
        bowler: 'a1',
      );
      d.ball(wicket: WicketType.bowled); // B all out 0

      const builder = ScorecardBuilder();
      final card = builder.build(d.state);
      expect(card.tossSummary, 'Alpha won the toss and chose to bat');
      expect(card.resultSummary, 'Alpha won by 6 runs');
      expect(card.innings.length, 2);
    });
  });
}
