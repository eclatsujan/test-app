import '../value_objects/enums.dart';

/// A batter's accumulated record within a single innings. Immutable; the engine
/// produces a new instance via [copyWith] on every relevant delivery.
class BatterInnings {
  const BatterInnings({
    required this.playerId,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.isOut = false,
    this.dismissalType,
    this.dismissedByBowlerId,
    this.fielderId,
    this.battingPosition,
  });

  final String playerId;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final bool isOut;
  final WicketType? dismissalType;
  final String? dismissedByBowlerId;
  final String? fielderId;

  /// Order in which the batter came to the crease (1-based).
  final int? battingPosition;

  /// Whether this batter has been dismissed *and* it counts as out (not a
  /// retired-hurt, who may resume).
  bool get isDismissed => isOut && dismissalType != WicketType.retiredHurt;

  double get strikeRate => balls == 0 ? 0 : (runs / balls) * 100;

  /// A batter who has faced at least one ball is considered to have batted.
  bool get hasBatted => balls > 0 || isOut;

  BatterInnings copyWith({
    int? runs,
    int? balls,
    int? fours,
    int? sixes,
    bool? isOut,
    WicketType? dismissalType,
    String? dismissedByBowlerId,
    String? fielderId,
    int? battingPosition,
  }) {
    return BatterInnings(
      playerId: playerId,
      runs: runs ?? this.runs,
      balls: balls ?? this.balls,
      fours: fours ?? this.fours,
      sixes: sixes ?? this.sixes,
      isOut: isOut ?? this.isOut,
      dismissalType: dismissalType ?? this.dismissalType,
      dismissedByBowlerId: dismissedByBowlerId ?? this.dismissedByBowlerId,
      fielderId: fielderId ?? this.fielderId,
      battingPosition: battingPosition ?? this.battingPosition,
    );
  }
}
