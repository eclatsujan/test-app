import 'entities/batter_innings.dart';
import 'entities/bowler_innings.dart';
import 'entities/delivery_record.dart';
import 'entities/fall_of_wicket.dart';
import 'entities/innings_state.dart';
import 'entities/match_state.dart';
import 'entities/partnership.dart';
import 'events/scoring_event.dart';
import 'rules/scoring_rules.dart';
import 'value_objects/enums.dart';

/// Thrown when an event is applied to an invalid match state (e.g. recording a
/// delivery before an innings has started).
class ScoringException implements Exception {
  ScoringException(this.message);
  final String message;
  @override
  String toString() => 'ScoringException: $message';
}

/// The pure-Dart cricket scoring engine.
///
/// It is the heart of the application: given the current [MatchState] and a
/// [ScoringEvent], it returns the next immutable [MatchState]. It has no
/// dependency on Flutter, Supabase, persistence or any state-management library,
/// which makes the scoring rules fully unit-testable and portable.
///
/// Determinism is guaranteed: applying the same ordered sequence of events to
/// the same initial state always yields the same result. This is what powers
/// undo (drop the last event and [replay]) and scorecard recalculation.
class ScoringEngine {
  const ScoringEngine();

  /// Folds [events] over [initial], returning the final state. Used to rebuild
  /// state from the event log and to implement undo.
  MatchState replay(MatchState initial, Iterable<ScoringEvent> events) {
    var state = initial;
    for (final event in events) {
      state = apply(state, event);
    }
    return state;
  }

  /// Applies a single [event] to [state] and returns the next state.
  MatchState apply(MatchState state, ScoringEvent event) {
    return switch (event) {
      InningsStarted() => _startInnings(state, event),
      DeliveryRecorded() => _recordDelivery(state, event),
      BatterChanged() => _changeBatter(state, event),
      BowlerChanged() => _changeBowler(state, event),
      InningsEnded() => _endInnings(state, event),
      MatchCompleted() => _completeMatch(state),
    };
  }

  // ---------------------------------------------------------------------------
  // Innings lifecycle
  // ---------------------------------------------------------------------------

  MatchState _startInnings(MatchState state, InningsStarted event) {
    if (event.strikerId == event.nonStrikerId) {
      throw ScoringException('Striker and non-striker must be different.');
    }

    final maxOvers = event.maxOvers ?? state.oversPerInnings;
    final maxWickets = event.maxWickets ?? state.defaultMaxWickets;

    // Convenience: derive the chase target from the first innings if not given.
    var target = event.targetRuns;
    if (target == null && event.inningsNumber >= 2 && state.firstInnings != null) {
      target = state.firstInnings!.totalRuns + 1;
    }

    final striker = BatterInnings(
      playerId: event.strikerId,
      battingPosition: 1,
    );
    final nonStriker = BatterInnings(
      playerId: event.nonStrikerId,
      battingPosition: 2,
    );
    final bowler = BowlerInnings(playerId: event.openingBowlerId);

    final innings = InningsState(
      inningsNumber: event.inningsNumber,
      battingTeamId: event.battingTeamId,
      bowlingTeamId: event.bowlingTeamId,
      maxOvers: maxOvers,
      maxWickets: maxWickets,
      status: InningsStatus.inProgress,
      targetRuns: target,
      strikerId: event.strikerId,
      nonStrikerId: event.nonStrikerId,
      currentBowlerId: event.openingBowlerId,
      batters: {
        event.strikerId: striker,
        event.nonStrikerId: nonStriker,
      },
      bowlers: {event.openingBowlerId: bowler},
      battingOrder: [event.strikerId, event.nonStrikerId],
      partnerships: [
        Partnership(
          batterAId: event.strikerId,
          batterBId: event.nonStrikerId,
        ),
      ],
    );

    final newInnings = [...state.innings, innings];
    return state.copyWith(
      innings: newInnings,
      currentInningsIndex: newInnings.length - 1,
      status: MatchStatus.inProgress,
    );
  }

  MatchState _endInnings(MatchState state, InningsEnded event) {
    final innings = _requireCurrentInnings(state);
    if (innings.status.isFinished) return state; // idempotent

    final status = switch (event.reason) {
      InningsEndReason.declared => InningsStatus.declared,
      InningsEndReason.abandoned => InningsStatus.abandoned,
      _ => InningsStatus.completed,
    };

    final ended = innings.copyWith(status: status, endReason: event.reason);
    return _maybeCompleteMatch(_replaceCurrentInnings(state, ended));
  }

  MatchState _completeMatch(MatchState state) {
    if (state.status == MatchStatus.completed) return state; // idempotent
    // Ensure the current innings is closed before completing.
    var next = state;
    final innings = state.currentInnings;
    if (innings != null && !innings.status.isFinished) {
      next = _replaceCurrentInnings(
        state,
        innings.copyWith(
          status: InningsStatus.completed,
          endReason: innings.naturalEndReason ?? InningsEndReason.declared,
        ),
      );
    }
    return _computeResult(next, force: true);
  }

  // ---------------------------------------------------------------------------
  // Batter / bowler changes
  // ---------------------------------------------------------------------------

  MatchState _changeBatter(MatchState state, BatterChanged event) {
    final innings = _requireCurrentInnings(state);

    final position = innings.battingOrder.length + 1;
    final batters = Map<String, BatterInnings>.from(innings.batters);
    batters.putIfAbsent(
      event.incomingBatterId,
      () => BatterInnings(
        playerId: event.incomingBatterId,
        battingPosition: position,
      ),
    );

    final battingOrder = innings.battingOrder.contains(event.incomingBatterId)
        ? innings.battingOrder
        : [...innings.battingOrder, event.incomingBatterId];

    var striker = innings.strikerId;
    var nonStriker = innings.nonStrikerId;
    if (event.toStrike) {
      striker = event.incomingBatterId;
    } else {
      nonStriker = event.incomingBatterId;
    }

    var partnerships = innings.partnerships;
    // Open a new partnership once both ends are occupied again.
    if (striker != null &&
        nonStriker != null &&
        (partnerships.isEmpty || !partnerships.last.isUnbeaten)) {
      partnerships = [
        ...partnerships,
        Partnership(batterAId: striker, batterBId: nonStriker),
      ];
    }

    final updated = innings.copyWith(
      strikerId: striker,
      nonStrikerId: nonStriker,
      batters: batters,
      battingOrder: battingOrder,
      partnerships: partnerships,
    );
    return _replaceCurrentInnings(state, updated);
  }

  MatchState _changeBowler(MatchState state, BowlerChanged event) {
    final innings = _requireCurrentInnings(state);
    final bowlers = Map<String, BowlerInnings>.from(innings.bowlers);
    bowlers.putIfAbsent(
      event.bowlerId,
      () => BowlerInnings(playerId: event.bowlerId),
    );
    final updated = innings.copyWith(
      currentBowlerId: event.bowlerId,
      bowlers: bowlers,
    );
    return _replaceCurrentInnings(state, updated);
  }

  // ---------------------------------------------------------------------------
  // The delivery: the core of the engine
  // ---------------------------------------------------------------------------

  MatchState _recordDelivery(MatchState state, DeliveryRecorded event) {
    final innings = _requireCurrentInnings(state);
    if (innings.status != InningsStatus.inProgress) {
      throw ScoringException('Cannot record a delivery: innings is not in progress.');
    }
    final strikerId = innings.strikerId;
    final nonStrikerId = innings.nonStrikerId;
    final bowlerId = innings.currentBowlerId;
    if (strikerId == null || nonStrikerId == null) {
      throw ScoringException('Both batters must be at the crease.');
    }
    if (bowlerId == null) {
      throw ScoringException('A bowler must be set before recording a delivery.');
    }
    if (event.runsOffBat < 0 || event.extras < 0) {
      throw ScoringException('Runs cannot be negative.');
    }

    final extraType = event.extraType;
    final isLegal = ScoringRules.isLegalDelivery(extraType);
    final faces = ScoringRules.batterFacesBall(extraType);
    final bowlerRuns = ScoringRules.runsChargedToBowler(
      runsOffBat: event.runsOffBat,
      extras: event.extras,
      extraType: extraType,
    );
    final physical = ScoringRules.physicalRunsRun(
      runsOffBat: event.runsOffBat,
      extras: event.extras,
      extraType: extraType,
    );

    final legalBefore = innings.legalBalls;
    final newLegalBalls = legalBefore + (isLegal ? 1 : 0);
    final newTotalRuns = innings.totalRuns + event.runsOffBat + event.extras;

    // Extras breakdown.
    var wides = innings.wides;
    var noBalls = innings.noBalls;
    var byes = innings.byes;
    var legByes = innings.legByes;
    var penalties = innings.penalties;
    switch (extraType) {
      case ExtraType.wide:
        wides += event.extras;
      case ExtraType.noBall:
        noBalls += event.extras;
      case ExtraType.bye:
        byes += event.extras;
      case ExtraType.legBye:
        legByes += event.extras;
      case ExtraType.penalty:
        penalties += event.extras;
      case null:
        break;
    }

    // Striker update.
    final batters = Map<String, BatterInnings>.from(innings.batters);
    final strikerRec = batters[strikerId] ?? BatterInnings(playerId: strikerId);
    batters[strikerId] = strikerRec.copyWith(
      runs: strikerRec.runs + event.runsOffBat,
      balls: strikerRec.balls + (faces ? 1 : 0),
      fours: strikerRec.fours + (event.runsOffBat == 4 ? 1 : 0),
      sixes: strikerRec.sixes + (event.runsOffBat == 6 ? 1 : 0),
    );

    // Bowler update.
    final bowlers = Map<String, BowlerInnings>.from(innings.bowlers);
    final bowlerRec = bowlers[bowlerId] ?? BowlerInnings(playerId: bowlerId);
    final isDot = isLegal && event.runsOffBat == 0 && event.extras == 0 && !event.isWicket;
    bowlers[bowlerId] = bowlerRec.copyWith(
      legalBalls: bowlerRec.legalBalls + (isLegal ? 1 : 0),
      runsConceded: bowlerRec.runsConceded + bowlerRuns,
      wides: bowlerRec.wides + (extraType == ExtraType.wide ? event.extras : 0),
      noBalls: bowlerRec.noBalls + (extraType == ExtraType.noBall ? 1 : 0),
      dots: bowlerRec.dots + (isDot ? 1 : 0),
    );

    // Build the delivery read-model record.
    final overNumber = legalBefore ~/ 6;
    final ballsInOver =
        innings.deliveries.where((d) => d.overNumber == overNumber).length;
    final record = DeliveryRecord(
      clientEventId: event.clientEventId,
      overNumber: overNumber,
      ballNumber: ballsInOver + 1,
      legalBallNumber: isLegal ? newLegalBalls : 0,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
      runsOffBat: event.runsOffBat,
      extras: event.extras,
      isLegalDelivery: isLegal,
      extraType: extraType,
      wicketType: event.wicketType,
      dismissedPlayerId: event.wicketType != null
          ? (event.dismissedPlayerId ?? strikerId)
          : null,
      fielderId: event.fielderId,
      notes: event.notes,
    );
    final deliveries = [...innings.deliveries, record];

    // Partnership update (runs include extras).
    var partnerships = innings.partnerships;
    if (partnerships.isNotEmpty && partnerships.last.isUnbeaten) {
      final current = partnerships.last;
      partnerships = [
        ...partnerships.sublist(0, partnerships.length - 1),
        current.copyWith(
          runs: current.runs + event.runsOffBat + event.extras,
          balls: current.balls + (isLegal ? 1 : 0),
        ),
      ];
    }

    var wickets = innings.wickets;
    var fallOfWickets = innings.fallOfWickets;

    // Wicket handling.
    if (event.wicketType != null) {
      final type = event.wicketType!;
      final dismissedId = event.dismissedPlayerId ?? strikerId;
      final bowlerCredited = ScoringRules.bowlerCreditedForWicket(type);

      final dismissedRec =
          batters[dismissedId] ?? BatterInnings(playerId: dismissedId);
      batters[dismissedId] = dismissedRec.copyWith(
        isOut: true,
        dismissalType: type,
        dismissedByBowlerId: bowlerCredited ? bowlerId : null,
        fielderId: event.fielderId,
      );

      if (bowlerCredited) {
        final br = bowlers[bowlerId]!;
        bowlers[bowlerId] = br.copyWith(wickets: br.wickets + 1);
      }

      if (ScoringRules.countsAsWicket(type)) {
        wickets += 1;
        fallOfWickets = [
          ...fallOfWickets,
          FallOfWicket(
            wicketNumber: wickets,
            teamRuns: newTotalRuns,
            legalBalls: newLegalBalls,
            dismissedPlayerId: dismissedId,
            wicketType: type,
            bowlerId: bowlerCredited ? bowlerId : null,
            fielderId: event.fielderId,
          ),
        ];
      }

      // Close the active partnership.
      if (partnerships.isNotEmpty && partnerships.last.isUnbeaten) {
        final current = partnerships.last;
        partnerships = [
          ...partnerships.sublist(0, partnerships.length - 1),
          current.copyWith(
            isUnbeaten: false,
            wicketNumber: ScoringRules.countsAsWicket(type) ? wickets : null,
          ),
        ];
      }
    }

    // Strike rotation: run rotation, then end-of-over rotation.
    final overCompleted = isLegal && newLegalBalls % 6 == 0;
    var newStriker = strikerId;
    var newNonStriker = nonStrikerId;
    if (ScoringRules.strikeRotatesOnRuns(physical)) {
      final t = newStriker;
      newStriker = newNonStriker;
      newNonStriker = t;
    }
    if (overCompleted) {
      final t = newStriker;
      newStriker = newNonStriker;
      newNonStriker = t;
    }

    // If a batter left the crease, vacate their end so a BatterChanged can fill
    // it. This covers bowled/caught/etc (striker out) and run-outs at either end.
    String? finalStriker = newStriker;
    String? finalNonStriker = newNonStriker;
    if (event.wicketType != null) {
      final dismissedId = event.dismissedPlayerId ?? strikerId;
      if (finalStriker == dismissedId) {
        finalStriker = null;
      } else if (finalNonStriker == dismissedId) {
        finalNonStriker = null;
      }
    }

    var updated = InningsState(
      inningsNumber: innings.inningsNumber,
      battingTeamId: innings.battingTeamId,
      bowlingTeamId: innings.bowlingTeamId,
      maxOvers: innings.maxOvers,
      maxWickets: innings.maxWickets,
      status: innings.status,
      targetRuns: innings.targetRuns,
      totalRuns: newTotalRuns,
      wickets: wickets,
      legalBalls: newLegalBalls,
      wides: wides,
      noBalls: noBalls,
      byes: byes,
      legByes: legByes,
      penalties: penalties,
      strikerId: finalStriker,
      nonStrikerId: finalNonStriker,
      currentBowlerId: bowlerId,
      batters: batters,
      bowlers: bowlers,
      battingOrder: innings.battingOrder,
      fallOfWickets: fallOfWickets,
      partnerships: partnerships,
      deliveries: deliveries,
      endReason: innings.endReason,
    );

    // Maiden detection at the end of a completed over.
    if (overCompleted) {
      updated = _applyMaidenIfAny(updated, overNumber, bowlerId);
    }

    // Auto-end the innings if a natural end condition is met.
    if (updated.shouldAutoEnd) {
      updated = updated.copyWith(
        status: InningsStatus.completed,
        endReason: updated.naturalEndReason,
      );
    }

    return _maybeCompleteMatch(_replaceCurrentInnings(state, updated));
  }

  /// If the completed over conceded no runs to the bowler, credit a maiden.
  InningsState _applyMaidenIfAny(
    InningsState innings,
    int overNumber,
    String bowlerId,
  ) {
    final overDeliveries =
        innings.deliveries.where((d) => d.overNumber == overNumber);
    if (overDeliveries.isEmpty) return innings;
    var conceded = 0;
    for (final d in overDeliveries) {
      conceded += ScoringRules.runsChargedToBowler(
        runsOffBat: d.runsOffBat,
        extras: d.extras,
        extraType: d.extraType,
      );
    }
    if (conceded != 0) return innings;
    final bowlers = Map<String, BowlerInnings>.from(innings.bowlers);
    final br = bowlers[bowlerId];
    if (br == null) return innings;
    bowlers[bowlerId] = br.copyWith(maidens: br.maidens + 1);
    return innings.copyWith(bowlers: bowlers);
  }

  // ---------------------------------------------------------------------------
  // Result determination
  // ---------------------------------------------------------------------------

  MatchState _maybeCompleteMatch(MatchState state) {
    final innings = state.innings;
    if (innings.length < 2) {
      // First innings finished -> innings break.
      if (innings.isNotEmpty &&
          innings.last.status.isFinished &&
          state.status != MatchStatus.completed) {
        return state.copyWith(status: MatchStatus.inningsBreak);
      }
      return state;
    }
    final allFinished = innings.every((i) => i.status.isFinished);
    if (!allFinished) return state;
    return _computeResult(state);
  }

  MatchState _computeResult(MatchState state, {bool force = false}) {
    if (state.innings.length < 2) {
      if (force) {
        return state.copyWith(
          status: MatchStatus.completed,
          isNoResult: true,
          resultSummary: 'No result',
        );
      }
      return state;
    }

    final first = state.innings[0];
    final second = state.innings[1];

    final teamFirst = first.battingTeamId;
    final teamSecond = second.battingTeamId;
    final r1 = first.totalRuns;
    final r2 = second.totalRuns;

    String summary;
    String? winner;
    var tie = false;

    if (r2 > r1) {
      winner = teamSecond;
      final byWickets = second.maxWickets - second.wickets;
      summary = '${state.nameFor(teamSecond)} won by $byWickets '
          '${byWickets == 1 ? 'wicket' : 'wickets'}';
    } else if (r1 > r2) {
      winner = teamFirst;
      final byRuns = r1 - r2;
      summary = '${state.nameFor(teamFirst)} won by $byRuns '
          '${byRuns == 1 ? 'run' : 'runs'}';
    } else {
      tie = true;
      summary = 'Match tied';
    }

    return state.copyWith(
      status: MatchStatus.completed,
      winnerTeamId: winner,
      resultSummary: summary,
      isTie: tie,
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  InningsState _requireCurrentInnings(MatchState state) {
    final innings = state.currentInnings;
    if (innings == null) {
      throw ScoringException('No active innings.');
    }
    return innings;
  }

  MatchState _replaceCurrentInnings(MatchState state, InningsState innings) {
    final list = [...state.innings];
    list[state.currentInningsIndex] = innings;
    return state.copyWith(innings: list);
  }
}
