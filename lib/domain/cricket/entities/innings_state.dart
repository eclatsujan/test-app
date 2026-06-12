import '../rules/scoring_rules.dart';
import '../value_objects/enums.dart';
import 'batter_innings.dart';
import 'bowler_innings.dart';
import 'delivery_record.dart';
import 'fall_of_wicket.dart';
import 'partnership.dart';

/// Immutable, fully-derived state of a single innings. Produced by folding
/// [ScoringEvent]s through the [ScoringEngine]. Acts as the read-model for the
/// live score and scorecard so neither has to be recomputed from raw events on
/// every render.
class InningsState {
  const InningsState({
    required this.inningsNumber,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.maxOvers,
    required this.maxWickets,
    this.status = InningsStatus.notStarted,
    this.targetRuns,
    this.totalRuns = 0,
    this.wickets = 0,
    this.legalBalls = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.byes = 0,
    this.legByes = 0,
    this.penalties = 0,
    this.strikerId,
    this.nonStrikerId,
    this.currentBowlerId,
    this.batters = const {},
    this.bowlers = const {},
    this.battingOrder = const [],
    this.fallOfWickets = const [],
    this.partnerships = const [],
    this.deliveries = const [],
    this.endReason,
  });

  final int inningsNumber;
  final String battingTeamId;
  final String bowlingTeamId;
  final int maxOvers;
  final int maxWickets;
  final InningsStatus status;

  /// Set on the chasing innings.
  final int? targetRuns;

  final int totalRuns;
  final int wickets;
  final int legalBalls;

  // Extras breakdown.
  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;
  final int penalties;

  final String? strikerId;
  final String? nonStrikerId;
  final String? currentBowlerId;

  final Map<String, BatterInnings> batters;
  final Map<String, BowlerInnings> bowlers;

  /// The order batters came to the crease, used to assign batting positions.
  final List<String> battingOrder;

  final List<FallOfWicket> fallOfWickets;

  /// All partnerships in order. The last entry is the current partnership while
  /// the innings is in progress.
  final List<Partnership> partnerships;

  final List<DeliveryRecord> deliveries;

  final InningsEndReason? endReason;

  int get extrasTotal => wides + noBalls + byes + legByes + penalties;

  String get oversString => ScoringRules.oversString(legalBalls);

  double get runRate =>
      ScoringRules.runRate(runs: totalRuns, legalBalls: legalBalls);

  int get maxLegalBalls => maxOvers * 6;

  int get legalBallsRemaining =>
      (maxLegalBalls - legalBalls).clamp(0, maxLegalBalls);

  bool get isAllOut => wickets >= maxWickets;

  bool get isOversComplete => maxOvers > 0 && legalBalls >= maxLegalBalls;

  bool get isTargetReached =>
      targetRuns != null && totalRuns >= targetRuns!;

  /// Runs still required to win the chase, or `null` if not a chase.
  int? get runsToWin =>
      targetRuns == null ? null : (targetRuns! - totalRuns).clamp(0, 1 << 30);

  double? get requiredRunRate => targetRuns == null
      ? null
      : ScoringRules.requiredRunRate(
          target: targetRuns!,
          currentRuns: totalRuns,
          legalBallsRemaining: legalBallsRemaining,
        );

  /// Whether any natural end condition is met (used by the engine to auto-end).
  bool get shouldAutoEnd =>
      isAllOut || isOversComplete || isTargetReached;

  InningsEndReason? get naturalEndReason {
    if (isTargetReached) return InningsEndReason.targetReached;
    if (isAllOut) return InningsEndReason.allOut;
    if (isOversComplete) return InningsEndReason.oversComplete;
    return null;
  }

  /// The current (unbroken) partnership, if any.
  Partnership? get currentPartnership =>
      partnerships.isNotEmpty && partnerships.last.isUnbeaten
          ? partnerships.last
          : null;

  /// The last [count] delivery records (most recent last).
  List<DeliveryRecord> lastDeliveries(int count) {
    if (deliveries.length <= count) return List.unmodifiable(deliveries);
    return List.unmodifiable(deliveries.sublist(deliveries.length - count));
  }

  InningsState copyWith({
    InningsStatus? status,
    int? targetRuns,
    int? totalRuns,
    int? wickets,
    int? legalBalls,
    int? wides,
    int? noBalls,
    int? byes,
    int? legByes,
    int? penalties,
    String? strikerId,
    String? nonStrikerId,
    String? currentBowlerId,
    Map<String, BatterInnings>? batters,
    Map<String, BowlerInnings>? bowlers,
    List<String>? battingOrder,
    List<FallOfWicket>? fallOfWickets,
    List<Partnership>? partnerships,
    List<DeliveryRecord>? deliveries,
    InningsEndReason? endReason,
  }) {
    return InningsState(
      inningsNumber: inningsNumber,
      battingTeamId: battingTeamId,
      bowlingTeamId: bowlingTeamId,
      maxOvers: maxOvers,
      maxWickets: maxWickets,
      status: status ?? this.status,
      targetRuns: targetRuns ?? this.targetRuns,
      totalRuns: totalRuns ?? this.totalRuns,
      wickets: wickets ?? this.wickets,
      legalBalls: legalBalls ?? this.legalBalls,
      wides: wides ?? this.wides,
      noBalls: noBalls ?? this.noBalls,
      byes: byes ?? this.byes,
      legByes: legByes ?? this.legByes,
      penalties: penalties ?? this.penalties,
      strikerId: strikerId ?? this.strikerId,
      nonStrikerId: nonStrikerId ?? this.nonStrikerId,
      currentBowlerId: currentBowlerId ?? this.currentBowlerId,
      batters: batters ?? this.batters,
      bowlers: bowlers ?? this.bowlers,
      battingOrder: battingOrder ?? this.battingOrder,
      fallOfWickets: fallOfWickets ?? this.fallOfWickets,
      partnerships: partnerships ?? this.partnerships,
      deliveries: deliveries ?? this.deliveries,
      endReason: endReason ?? this.endReason,
    );
  }
}
