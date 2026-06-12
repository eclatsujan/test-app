/// Pure-Dart enums and small value objects for the cricket domain.
///
/// These intentionally have no dependency on Flutter, Supabase, or any
/// persistence layer. Every enum exposes a stable [wire] string so it can be
/// serialised consistently across the local DB, Supabase, and event log.
library;

/// A player's primary role within a team.
enum PlayerRole {
  batter,
  bowler,
  allRounder,
  wicketkeeper,
  unknown;

  String get wire => switch (this) {
        PlayerRole.batter => 'batter',
        PlayerRole.bowler => 'bowler',
        PlayerRole.allRounder => 'all_rounder',
        PlayerRole.wicketkeeper => 'wicketkeeper',
        PlayerRole.unknown => 'unknown',
      };

  static PlayerRole fromWire(String? value) => switch (value) {
        'batter' => PlayerRole.batter,
        'bowler' => PlayerRole.bowler,
        'all_rounder' => PlayerRole.allRounder,
        'wicketkeeper' => PlayerRole.wicketkeeper,
        _ => PlayerRole.unknown,
      };
}

/// A batter's handedness.
enum BattingStyle {
  rightHandBat,
  leftHandBat,
  unknown;

  String get wire => switch (this) {
        BattingStyle.rightHandBat => 'right_hand_bat',
        BattingStyle.leftHandBat => 'left_hand_bat',
        BattingStyle.unknown => 'unknown',
      };

  static BattingStyle fromWire(String? value) => switch (value) {
        'right_hand_bat' => BattingStyle.rightHandBat,
        'left_hand_bat' => BattingStyle.leftHandBat,
        _ => BattingStyle.unknown,
      };
}

/// A bowler's action/type.
enum BowlingStyle {
  rightArmFast,
  rightArmMedium,
  rightArmSpin,
  leftArmFast,
  leftArmMedium,
  leftArmSpin,
  wicketkeeper,
  unknown;

  String get wire => switch (this) {
        BowlingStyle.rightArmFast => 'right_arm_fast',
        BowlingStyle.rightArmMedium => 'right_arm_medium',
        BowlingStyle.rightArmSpin => 'right_arm_spin',
        BowlingStyle.leftArmFast => 'left_arm_fast',
        BowlingStyle.leftArmMedium => 'left_arm_medium',
        BowlingStyle.leftArmSpin => 'left_arm_spin',
        BowlingStyle.wicketkeeper => 'wicketkeeper',
        BowlingStyle.unknown => 'unknown',
      };

  static BowlingStyle fromWire(String? value) => switch (value) {
        'right_arm_fast' => BowlingStyle.rightArmFast,
        'right_arm_medium' => BowlingStyle.rightArmMedium,
        'right_arm_spin' => BowlingStyle.rightArmSpin,
        'left_arm_fast' => BowlingStyle.leftArmFast,
        'left_arm_medium' => BowlingStyle.leftArmMedium,
        'left_arm_spin' => BowlingStyle.leftArmSpin,
        'wicketkeeper' => BowlingStyle.wicketkeeper,
        _ => BowlingStyle.unknown,
      };
}

/// The type of an extra delivery. A `null` extra type on a delivery means a
/// normal legal delivery with no extras.
enum ExtraType {
  wide,
  noBall,
  bye,
  legBye,
  penalty;

  String get wire => switch (this) {
        ExtraType.wide => 'wide',
        ExtraType.noBall => 'no_ball',
        ExtraType.bye => 'bye',
        ExtraType.legBye => 'leg_bye',
        ExtraType.penalty => 'penalty',
      };

  static ExtraType? fromWire(String? value) => switch (value) {
        'wide' => ExtraType.wide,
        'no_ball' => ExtraType.noBall,
        'bye' => ExtraType.bye,
        'leg_bye' => ExtraType.legBye,
        'penalty' => ExtraType.penalty,
        _ => null,
      };
}

/// How a batter was dismissed.
enum WicketType {
  bowled,
  caught,
  lbw,
  runOut,
  stumped,
  hitWicket,
  retiredHurt,
  retiredOut,
  obstructingField,
  handledBall,
  timedOut;

  String get wire => switch (this) {
        WicketType.bowled => 'bowled',
        WicketType.caught => 'caught',
        WicketType.lbw => 'lbw',
        WicketType.runOut => 'run_out',
        WicketType.stumped => 'stumped',
        WicketType.hitWicket => 'hit_wicket',
        WicketType.retiredHurt => 'retired_hurt',
        WicketType.retiredOut => 'retired_out',
        WicketType.obstructingField => 'obstructing_field',
        WicketType.handledBall => 'handled_ball',
        WicketType.timedOut => 'timed_out',
      };

  static WicketType? fromWire(String? value) => switch (value) {
        'bowled' => WicketType.bowled,
        'caught' => WicketType.caught,
        'lbw' => WicketType.lbw,
        'run_out' => WicketType.runOut,
        'stumped' => WicketType.stumped,
        'hit_wicket' => WicketType.hitWicket,
        'retired_hurt' => WicketType.retiredHurt,
        'retired_out' => WicketType.retiredOut,
        'obstructing_field' => WicketType.obstructingField,
        'handled_ball' => WicketType.handledBall,
        'timed_out' => WicketType.timedOut,
        _ => null,
      };
}

/// Lifecycle status of an innings.
enum InningsStatus {
  notStarted,
  inProgress,
  completed,
  declared,
  abandoned;

  String get wire => switch (this) {
        InningsStatus.notStarted => 'not_started',
        InningsStatus.inProgress => 'in_progress',
        InningsStatus.completed => 'completed',
        InningsStatus.declared => 'declared',
        InningsStatus.abandoned => 'abandoned',
      };

  bool get isFinished =>
      this == InningsStatus.completed ||
      this == InningsStatus.declared ||
      this == InningsStatus.abandoned;
}

/// Lifecycle status of a match.
enum MatchStatus {
  scheduled,
  tossCompleted,
  inProgress,
  inningsBreak,
  paused,
  completed,
  abandoned,
  cancelled;

  String get wire => switch (this) {
        MatchStatus.scheduled => 'scheduled',
        MatchStatus.tossCompleted => 'toss_completed',
        MatchStatus.inProgress => 'in_progress',
        MatchStatus.inningsBreak => 'innings_break',
        MatchStatus.paused => 'paused',
        MatchStatus.completed => 'completed',
        MatchStatus.abandoned => 'abandoned',
        MatchStatus.cancelled => 'cancelled',
      };
}

/// Decision made by the toss-winning captain.
enum TossDecision {
  bat,
  bowl;

  String get wire => this == TossDecision.bat ? 'bat' : 'bowl';

  static TossDecision? fromWire(String? value) => switch (value) {
        'bat' => TossDecision.bat,
        'bowl' => TossDecision.bowl,
        _ => null,
      };
}

/// The reason an innings ended. Used to keep [InningsEnded] explicit and to
/// drive the result calculation.
enum InningsEndReason {
  allOut,
  oversComplete,
  targetReached,
  declared,
  abandoned;

  String get wire => switch (this) {
        InningsEndReason.allOut => 'all_out',
        InningsEndReason.oversComplete => 'overs_complete',
        InningsEndReason.targetReached => 'target_reached',
        InningsEndReason.declared => 'declared',
        InningsEndReason.abandoned => 'abandoned',
      };
}
