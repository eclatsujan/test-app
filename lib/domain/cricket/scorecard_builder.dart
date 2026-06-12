import 'entities/innings_state.dart';
import 'entities/match_state.dart';
import 'services/scorecard.dart';

/// Builds a [Scorecard] read-model from [MatchState]. Like [ScoreCalculator],
/// it only reads aggregated state, so corrections can be applied by replaying
/// events and rebuilding the scorecard cheaply.
class ScorecardBuilder {
  const ScorecardBuilder();

  Scorecard build(MatchState match) {
    return Scorecard(
      matchId: match.matchId,
      tossSummary: _tossSummary(match),
      resultSummary: match.resultSummary,
      innings: match.innings.map((i) => buildInnings(match, i)).toList(),
    );
  }

  InningsScorecard buildInnings(MatchState match, InningsState innings) {
    // Batting rows in the order players came to the crease.
    final batting = <BattingEntry>[];
    for (final playerId in innings.battingOrder) {
      final b = innings.batters[playerId];
      if (b == null) continue;
      batting.add(
        BattingEntry(
          playerId: playerId,
          runs: b.runs,
          balls: b.balls,
          fours: b.fours,
          sixes: b.sixes,
          strikeRate: b.strikeRate,
          isOut: b.isOut,
          didNotBat: !b.hasBatted && !b.isOut,
          battingPosition: b.battingPosition,
          dismissalType: b.dismissalType,
          bowlerId: b.dismissedByBowlerId,
          fielderId: b.fielderId,
        ),
      );
    }

    // Bowling rows in the order bowlers first bowled.
    final bowling = <BowlingEntry>[];
    for (final entry in innings.bowlers.entries) {
      final bw = entry.value;
      bowling.add(
        BowlingEntry(
          playerId: bw.playerId,
          oversString: bw.oversString,
          maidens: bw.maidens,
          runsConceded: bw.runsConceded,
          wickets: bw.wickets,
          economy: bw.economy,
          wides: bw.wides,
          noBalls: bw.noBalls,
        ),
      );
    }

    return InningsScorecard(
      inningsNumber: innings.inningsNumber,
      battingTeamId: innings.battingTeamId,
      bowlingTeamId: innings.bowlingTeamId,
      battingTeamName: match.nameFor(innings.battingTeamId),
      bowlingTeamName: match.nameFor(innings.bowlingTeamId),
      totalRuns: innings.totalRuns,
      wickets: innings.wickets,
      oversString: innings.oversString,
      status: innings.status,
      batting: batting,
      bowling: bowling,
      fallOfWickets: innings.fallOfWickets,
      partnerships: innings.partnerships,
      extrasTotal: innings.extrasTotal,
      wides: innings.wides,
      noBalls: innings.noBalls,
      byes: innings.byes,
      legByes: innings.legByes,
      penalties: innings.penalties,
      targetRuns: innings.targetRuns,
    );
  }

  String? _tossSummary(MatchState match) {
    final winner = match.tossWinnerTeamId;
    final decision = match.tossDecision;
    if (winner == null || decision == null) return null;
    final verb = decision.wire == 'bat' ? 'bat' : 'bowl';
    return '${match.nameFor(winner)} won the toss and chose to $verb';
  }
}
