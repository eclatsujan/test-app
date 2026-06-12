import 'dart:convert';

import '../../domain/cricket/cricket.dart';

/// Serialises [ScoringEvent]s to/from JSON for local persistence and remote
/// sync. Lives in the infrastructure layer so the domain stays free of any
/// serialisation concerns.
///
/// The on-the-wire format is a discriminated map: a stable `type` string plus
/// the event's fields. Enums are encoded via their `wire` value so the same
/// payload is valid for the local Drift DB and for Supabase.
class ScoringEventCodec {
  const ScoringEventCodec();

  static const String typeInningsStarted = 'innings_started';
  static const String typeDeliveryRecorded = 'delivery_recorded';
  static const String typeBatterChanged = 'batter_changed';
  static const String typeBowlerChanged = 'bowler_changed';
  static const String typeInningsEnded = 'innings_ended';
  static const String typeMatchCompleted = 'match_completed';

  /// The stable discriminator for [event].
  String typeOf(ScoringEvent event) => switch (event) {
        InningsStarted() => typeInningsStarted,
        DeliveryRecorded() => typeDeliveryRecorded,
        BatterChanged() => typeBatterChanged,
        BowlerChanged() => typeBowlerChanged,
        InningsEnded() => typeInningsEnded,
        MatchCompleted() => typeMatchCompleted,
      };

  Map<String, dynamic> toMap(ScoringEvent event) {
    final base = <String, dynamic>{
      'type': typeOf(event),
      'clientEventId': event.clientEventId,
      'occurredAt': event.occurredAt?.toIso8601String(),
    };
    switch (event) {
      case InningsStarted():
        base.addAll({
          'inningsNumber': event.inningsNumber,
          'battingTeamId': event.battingTeamId,
          'bowlingTeamId': event.bowlingTeamId,
          'strikerId': event.strikerId,
          'nonStrikerId': event.nonStrikerId,
          'openingBowlerId': event.openingBowlerId,
          'targetRuns': event.targetRuns,
          'maxOvers': event.maxOvers,
          'maxWickets': event.maxWickets,
        });
      case DeliveryRecorded():
        base.addAll({
          'runsOffBat': event.runsOffBat,
          'extras': event.extras,
          'extraType': event.extraType?.wire,
          'wicketType': event.wicketType?.wire,
          'dismissedPlayerId': event.dismissedPlayerId,
          'fielderId': event.fielderId,
          'notes': event.notes,
        });
      case BatterChanged():
        base.addAll({
          'incomingBatterId': event.incomingBatterId,
          'toStrike': event.toStrike,
        });
      case BowlerChanged():
        base.addAll({'bowlerId': event.bowlerId});
      case InningsEnded():
        base.addAll({'reason': event.reason.wire});
      case MatchCompleted():
        break;
    }
    return base;
  }

  String encode(ScoringEvent event) => jsonEncode(toMap(event));

  ScoringEvent decode(String payload) =>
      fromMap(jsonDecode(payload) as Map<String, dynamic>);

  ScoringEvent fromMap(Map<String, dynamic> map) {
    final type = map['type'] as String;
    final clientEventId = map['clientEventId'] as String;
    final occurredAt = map['occurredAt'] == null
        ? null
        : DateTime.parse(map['occurredAt'] as String);

    switch (type) {
      case typeInningsStarted:
        return InningsStarted(
          clientEventId: clientEventId,
          occurredAt: occurredAt,
          inningsNumber: map['inningsNumber'] as int,
          battingTeamId: map['battingTeamId'] as String,
          bowlingTeamId: map['bowlingTeamId'] as String,
          strikerId: map['strikerId'] as String,
          nonStrikerId: map['nonStrikerId'] as String,
          openingBowlerId: map['openingBowlerId'] as String,
          targetRuns: map['targetRuns'] as int?,
          maxOvers: map['maxOvers'] as int?,
          maxWickets: map['maxWickets'] as int?,
        );
      case typeDeliveryRecorded:
        return DeliveryRecorded(
          clientEventId: clientEventId,
          occurredAt: occurredAt,
          runsOffBat: (map['runsOffBat'] as int?) ?? 0,
          extras: (map['extras'] as int?) ?? 0,
          extraType: ExtraType.fromWire(map['extraType'] as String?),
          wicketType: WicketType.fromWire(map['wicketType'] as String?),
          dismissedPlayerId: map['dismissedPlayerId'] as String?,
          fielderId: map['fielderId'] as String?,
          notes: map['notes'] as String?,
        );
      case typeBatterChanged:
        return BatterChanged(
          clientEventId: clientEventId,
          occurredAt: occurredAt,
          incomingBatterId: map['incomingBatterId'] as String,
          toStrike: (map['toStrike'] as bool?) ?? true,
        );
      case typeBowlerChanged:
        return BowlerChanged(
          clientEventId: clientEventId,
          occurredAt: occurredAt,
          bowlerId: map['bowlerId'] as String,
        );
      case typeInningsEnded:
        return InningsEnded(
          clientEventId: clientEventId,
          occurredAt: occurredAt,
          reason: _reasonFromWire(map['reason'] as String?),
        );
      case typeMatchCompleted:
        return MatchCompleted(
          clientEventId: clientEventId,
          occurredAt: occurredAt,
        );
      default:
        throw FormatException('Unknown scoring event type: $type');
    }
  }

  InningsEndReason _reasonFromWire(String? value) => switch (value) {
        'all_out' => InningsEndReason.allOut,
        'overs_complete' => InningsEndReason.oversComplete,
        'target_reached' => InningsEndReason.targetReached,
        'declared' => InningsEndReason.declared,
        'abandoned' => InningsEndReason.abandoned,
        _ => throw FormatException('Unknown innings end reason: $value'),
      };
}
