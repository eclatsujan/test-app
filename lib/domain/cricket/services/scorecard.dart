import '../entities/fall_of_wicket.dart';
import '../entities/partnership.dart';
import '../value_objects/enums.dart';

/// One batter's row on the scorecard. Player names are intentionally not
/// resolved here; the presentation layer maps ids to names.
class BattingEntry {
  const BattingEntry({
    required this.playerId,
    required this.runs,
    required this.balls,
    required this.fours,
    required this.sixes,
    required this.strikeRate,
    required this.isOut,
    required this.didNotBat,
    this.battingPosition,
    this.dismissalType,
    this.bowlerId,
    this.fielderId,
  });

  final String playerId;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final double strikeRate;
  final bool isOut;
  final bool didNotBat;
  final int? battingPosition;
  final WicketType? dismissalType;
  final String? bowlerId;
  final String? fielderId;

  bool get isNotOut => !isOut && !didNotBat;
}

/// One bowler's row on the scorecard.
class BowlingEntry {
  const BowlingEntry({
    required this.playerId,
    required this.oversString,
    required this.maidens,
    required this.runsConceded,
    required this.wickets,
    required this.economy,
    required this.wides,
    required this.noBalls,
  });

  final String playerId;
  final String oversString;
  final int maidens;
  final int runsConceded;
  final int wickets;
  final double economy;
  final int wides;
  final int noBalls;
}

/// Full scorecard for a single innings.
class InningsScorecard {
  const InningsScorecard({
    required this.inningsNumber,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.battingTeamName,
    required this.bowlingTeamName,
    required this.totalRuns,
    required this.wickets,
    required this.oversString,
    required this.status,
    required this.batting,
    required this.bowling,
    required this.fallOfWickets,
    required this.partnerships,
    required this.extrasTotal,
    required this.wides,
    required this.noBalls,
    required this.byes,
    required this.legByes,
    required this.penalties,
    this.targetRuns,
  });

  final int inningsNumber;
  final String battingTeamId;
  final String bowlingTeamId;
  final String battingTeamName;
  final String bowlingTeamName;
  final int totalRuns;
  final int wickets;
  final String oversString;
  final InningsStatus status;
  final List<BattingEntry> batting;
  final List<BowlingEntry> bowling;
  final List<FallOfWicket> fallOfWickets;
  final List<Partnership> partnerships;
  final int extrasTotal;
  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;
  final int penalties;
  final int? targetRuns;

  String get scoreLine => '$totalRuns/$wickets ($oversString)';
}

/// Complete match scorecard, one [InningsScorecard] per innings.
class Scorecard {
  const Scorecard({
    required this.matchId,
    required this.innings,
    this.tossSummary,
    this.resultSummary,
  });

  final String matchId;
  final List<InningsScorecard> innings;
  final String? tossSummary;
  final String? resultSummary;
}
