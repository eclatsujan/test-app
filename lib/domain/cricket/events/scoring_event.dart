import '../value_objects/enums.dart';

/// Base type for every domain event the [ScoringEngine] understands.
///
/// Events are the source of truth: the live score, scorecard, player stats and
/// match result are all derived by folding these events over match state. Each
/// event is immutable and carries a [clientEventId] so the offline sync layer
/// can deduplicate events safely.
sealed class ScoringEvent {
  const ScoringEvent({
    required this.clientEventId,
    this.occurredAt,
  });

  /// Globally-unique id generated on the device that recorded the event.
  /// Used to prevent duplicate delivery events after a retry.
  final String clientEventId;

  /// When the event occurred (optional; useful for audit & ordering).
  final DateTime? occurredAt;
}

/// Marks the start of an innings and sets the opening participants.
class InningsStarted extends ScoringEvent {
  const InningsStarted({
    required super.clientEventId,
    required this.inningsNumber,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.strikerId,
    required this.nonStrikerId,
    required this.openingBowlerId,
    this.targetRuns,
    this.maxOvers,
    this.maxWickets,
    super.occurredAt,
  });

  final int inningsNumber;
  final String battingTeamId;
  final String bowlingTeamId;
  final String strikerId;
  final String nonStrikerId;
  final String openingBowlerId;

  /// Set for the chasing innings.
  final int? targetRuns;

  /// Overrides for this innings (otherwise inherited from match config).
  final int? maxOvers;
  final int? maxWickets;
}

/// A single delivery. This is the primary scoring event and captures runs off
/// the bat, extras and any wicket that occurred on the ball.
class DeliveryRecorded extends ScoringEvent {
  const DeliveryRecorded({
    required super.clientEventId,
    this.runsOffBat = 0,
    this.extras = 0,
    this.extraType,
    this.wicketType,
    this.dismissedPlayerId,
    this.fielderId,
    this.notes,
    super.occurredAt,
  });

  /// Runs credited to the striker.
  final int runsOffBat;

  /// Total extra runs added to the team for this delivery.
  final int extras;

  /// `null` for a normal legal delivery.
  final ExtraType? extraType;

  /// Set when a wicket falls on this delivery.
  final WicketType? wicketType;

  /// Which batter was dismissed (defaults to the striker when `null`).
  final String? dismissedPlayerId;

  /// Fielder involved in a catch / run-out / stumping.
  final String? fielderId;

  final String? notes;

  bool get isWicket => wicketType != null;
}

/// A new batter comes to the crease, typically after a wicket.
class BatterChanged extends ScoringEvent {
  const BatterChanged({
    required super.clientEventId,
    required this.incomingBatterId,
    this.toStrike = true,
    super.occurredAt,
  });

  final String incomingBatterId;

  /// Whether the incoming batter takes strike (true) or goes to the
  /// non-striker's end (false).
  final bool toStrike;
}

/// The bowling team changes the bowler (e.g. at the start of an over).
class BowlerChanged extends ScoringEvent {
  const BowlerChanged({
    required super.clientEventId,
    required this.bowlerId,
    super.occurredAt,
  });

  final String bowlerId;
}

/// Explicitly ends the current innings. The engine also auto-detects natural
/// endings (all out / overs complete / target reached); this event is required
/// for declarations and abandonments.
class InningsEnded extends ScoringEvent {
  const InningsEnded({
    required super.clientEventId,
    required this.reason,
    super.occurredAt,
  });

  final InningsEndReason reason;
}

/// Marks the match complete. The engine computes the winner & result summary.
class MatchCompleted extends ScoringEvent {
  const MatchCompleted({
    required super.clientEventId,
    super.occurredAt,
  });
}
