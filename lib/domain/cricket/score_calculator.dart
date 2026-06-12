import 'entities/innings_state.dart';
import 'entities/match_state.dart';
import 'services/live_score.dart';

/// Derives the [LiveScore] read-model from match state. Pure and cheap: it only
/// reads already-aggregated fields from [InningsState], so it can be called on
/// every render without recomputing from raw events.
class ScoreCalculator {
  const ScoreCalculator({this.lastBallsWindow = 6});

  /// How many recent deliveries to expose in [LiveScore.lastDeliveries].
  final int lastBallsWindow;

  /// Builds a live score for the current innings, or `null` if none is active.
  LiveScore? liveScore(MatchState match) {
    final innings = match.currentInnings;
    if (innings == null) return null;
    return liveScoreFor(match, innings);
  }

  LiveScore liveScoreFor(MatchState match, InningsState innings) {
    final partnership = innings.currentPartnership;
    return LiveScore(
      battingTeamId: innings.battingTeamId,
      bowlingTeamId: innings.bowlingTeamId,
      battingTeamName: match.nameFor(innings.battingTeamId),
      bowlingTeamName: match.nameFor(innings.bowlingTeamId),
      runs: innings.totalRuns,
      wickets: innings.wickets,
      legalBalls: innings.legalBalls,
      oversString: innings.oversString,
      runRate: innings.runRate,
      extrasTotal: innings.extrasTotal,
      lastDeliveries: innings.lastDeliveries(lastBallsWindow),
      fallOfWickets: innings.fallOfWickets,
      strikerId: innings.strikerId,
      nonStrikerId: innings.nonStrikerId,
      bowlerId: innings.currentBowlerId,
      target: innings.targetRuns,
      requiredRunRate: innings.requiredRunRate,
      runsToWin: innings.runsToWin,
      ballsRemaining:
          innings.targetRuns == null ? null : innings.legalBallsRemaining,
      partnershipRuns: partnership?.runs,
      partnershipBalls: partnership?.balls,
    );
  }
}
