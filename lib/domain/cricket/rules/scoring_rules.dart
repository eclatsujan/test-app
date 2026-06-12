import '../value_objects/enums.dart';

/// Stateless, pure functions that encode the laws of cricket scoring used by
/// the [ScoringEngine]. Keeping these isolated makes them trivially testable
/// and reusable.
///
/// Conventions used across the engine:
/// * `runsOffBat` are runs credited to the striker.
/// * `extras` are the *total* extra runs added to the team for the delivery,
///   including any penalty run for a wide/no-ball plus runs physically run.
class ScoringRules {
  const ScoringRules._();

  /// Whether a delivery counts towards the over (i.e. a "legal" ball).
  ///
  /// Wides and no-balls do not count. Byes, leg-byes, penalties and normal
  /// deliveries do count. (With the MVP's single [ExtraType] field a bye/leg-bye
  /// cannot be combined with a no-ball, so this rule is unambiguous.)
  static bool isLegalDelivery(ExtraType? extraType) {
    return extraType != ExtraType.wide && extraType != ExtraType.noBall;
  }

  /// Whether the striker is considered to have faced a ball.
  ///
  /// A wide is not faced by the batter; everything else (including no-balls) is.
  static bool batterFacesBall(ExtraType? extraType) {
    return extraType != ExtraType.wide;
  }

  /// Runs charged against the bowler's analysis for this delivery.
  ///
  /// Runs off the bat and wide/no-ball penalty runs are charged to the bowler.
  /// Byes, leg-byes and penalty runs are not.
  static int runsChargedToBowler({
    required int runsOffBat,
    required int extras,
    required ExtraType? extraType,
  }) {
    final extraCharged =
        (extraType == ExtraType.wide || extraType == ExtraType.noBall)
            ? extras
            : 0;
    return runsOffBat + extraCharged;
  }

  /// The number of runs the batters physically completed by running (or hitting
  /// boundaries). This determines strike rotation.
  ///
  /// * normal / no extra: all [runsOffBat].
  /// * bye / leg-bye: all [extras] were run.
  /// * wide: [extras] minus the single wide penalty were run.
  /// * no-ball: [runsOffBat] were run (the lone no-ball penalty is not run).
  /// * penalty: awarded, never run.
  static int physicalRunsRun({
    required int runsOffBat,
    required int extras,
    required ExtraType? extraType,
  }) {
    return switch (extraType) {
      null => runsOffBat,
      ExtraType.bye => extras,
      ExtraType.legBye => extras,
      ExtraType.wide => (extras - 1).clamp(0, 1 << 30),
      ExtraType.noBall => runsOffBat,
      ExtraType.penalty => 0,
    };
  }

  /// Whether the bowler is credited with the wicket.
  ///
  /// Run-outs, retirements, obstruction, handled-ball and timed-out are not
  /// credited to the bowler.
  static bool bowlerCreditedForWicket(WicketType type) {
    return switch (type) {
      WicketType.bowled ||
      WicketType.caught ||
      WicketType.lbw ||
      WicketType.stumped ||
      WicketType.hitWicket =>
        true,
      WicketType.runOut ||
      WicketType.retiredHurt ||
      WicketType.retiredOut ||
      WicketType.obstructingField ||
      WicketType.handledBall ||
      WicketType.timedOut =>
        false,
    };
  }

  /// Whether the dismissal removes a batter from the crease and counts as a
  /// team wicket. `retired_hurt` does not count as a wicket (the batter may
  /// resume), whereas every other dismissal does.
  static bool countsAsWicket(WicketType type) {
    return type != WicketType.retiredHurt;
  }

  /// Whether the striker rotates given the physical runs run on the delivery.
  static bool strikeRotatesOnRuns(int physicalRuns) => physicalRuns.isOdd;

  /// Format a number of legal balls as an overs string, e.g. 13 -> "2.1".
  static String oversString(int legalBalls) {
    final completed = legalBalls ~/ 6;
    final balls = legalBalls % 6;
    return '$completed.$balls';
  }

  /// Overs expressed as a double for run-rate maths, e.g. 13 balls -> 2.1667.
  static double oversAsDouble(int legalBalls) => legalBalls / 6.0;

  /// Run rate = runs per (6-ball) over.
  static double runRate({required int runs, required int legalBalls}) {
    if (legalBalls == 0) return 0;
    return runs / (legalBalls / 6.0);
  }

  /// Required run rate for a chase, or `null` if not applicable.
  static double? requiredRunRate({
    required int target,
    required int currentRuns,
    required int legalBallsRemaining,
  }) {
    if (legalBallsRemaining <= 0) return null;
    final runsNeeded = target - currentRuns;
    if (runsNeeded <= 0) return 0;
    return runsNeeded / (legalBallsRemaining / 6.0);
  }
}
