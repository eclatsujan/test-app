import '../value_objects/enums.dart';

/// A record of a wicket falling: the team score and over at which it happened.
class FallOfWicket {
  const FallOfWicket({
    required this.wicketNumber,
    required this.teamRuns,
    required this.legalBalls,
    required this.dismissedPlayerId,
    required this.wicketType,
    this.bowlerId,
    this.fielderId,
  });

  /// 1 for the first wicket, 2 for the second, etc.
  final int wicketNumber;

  /// Team total at the moment the wicket fell.
  final int teamRuns;

  /// Legal balls bowled when the wicket fell (for the overs display).
  final int legalBalls;

  final String dismissedPlayerId;
  final WicketType wicketType;
  final String? bowlerId;
  final String? fielderId;
}
