import '../entities/delivery_record.dart';
import '../entities/fall_of_wicket.dart';

/// An immutable snapshot of everything the live-score screen needs. Built from
/// [MatchState] by [ScoreCalculator]; never recomputed from raw events.
class LiveScore {
  const LiveScore({
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.battingTeamName,
    required this.bowlingTeamName,
    required this.runs,
    required this.wickets,
    required this.legalBalls,
    required this.oversString,
    required this.runRate,
    required this.extrasTotal,
    required this.lastDeliveries,
    required this.fallOfWickets,
    this.strikerId,
    this.nonStrikerId,
    this.bowlerId,
    this.target,
    this.requiredRunRate,
    this.runsToWin,
    this.ballsRemaining,
    this.partnershipRuns,
    this.partnershipBalls,
  });

  final String battingTeamId;
  final String bowlingTeamId;
  final String battingTeamName;
  final String bowlingTeamName;

  final int runs;
  final int wickets;
  final int legalBalls;
  final String oversString;
  final double runRate;
  final int extrasTotal;

  /// Most recent deliveries (oldest first), for the "last six balls" strip.
  final List<DeliveryRecord> lastDeliveries;
  final List<FallOfWicket> fallOfWickets;

  final String? strikerId;
  final String? nonStrikerId;
  final String? bowlerId;

  // Chase context (null in the first innings).
  final int? target;
  final double? requiredRunRate;
  final int? runsToWin;
  final int? ballsRemaining;

  final int? partnershipRuns;
  final int? partnershipBalls;

  bool get isChase => target != null;

  /// Compact labels for the last-six-balls strip, e.g. ["1", "W", "4", "1wd"].
  List<String> get lastSixLabels =>
      lastDeliveries.map((d) => d.shortLabel).toList(growable: false);

  String get scoreLine => '$runs/$wickets';
}
