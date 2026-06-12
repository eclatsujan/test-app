import 'package:cricket_scorer/domain/cricket/cricket.dart';

/// Test helper that wraps a [ScoringEngine] and a running [MatchState] so tests
/// read like a scoring session. Generates unique `clientEventId`s automatically.
class MatchDriver {
  MatchDriver({
    int overs = 2,
    int players = 11,
    String teamAName = 'Alpha',
    String teamBName = 'Bravo',
  }) : state = MatchState(
          matchId: 'm1',
          teamAId: 'A',
          teamBId: 'B',
          teamAName: teamAName,
          teamBName: teamBName,
          oversPerInnings: overs,
          playersPerSide: players,
        );

  final ScoringEngine engine = const ScoringEngine();
  MatchState state;

  int _seq = 0;
  final List<ScoringEvent> log = [];

  String _id() => 'evt-${_seq++}';

  MatchState _apply(ScoringEvent event) {
    log.add(event);
    state = engine.apply(state, event);
    return state;
  }

  MatchState startInnings({
    required int number,
    required String battingTeamId,
    required String bowlingTeamId,
    required String striker,
    required String nonStriker,
    required String bowler,
    int? target,
    int? maxOvers,
    int? maxWickets,
  }) {
    return _apply(InningsStarted(
      clientEventId: _id(),
      inningsNumber: number,
      battingTeamId: battingTeamId,
      bowlingTeamId: bowlingTeamId,
      strikerId: striker,
      nonStrikerId: nonStriker,
      openingBowlerId: bowler,
      targetRuns: target,
      maxOvers: maxOvers,
      maxWickets: maxWickets,
    ));
  }

  MatchState ball({
    int runs = 0,
    int extras = 0,
    ExtraType? extra,
    WicketType? wicket,
    String? dismissed,
    String? fielder,
    String? notes,
  }) {
    return _apply(DeliveryRecorded(
      clientEventId: _id(),
      runsOffBat: runs,
      extras: extras,
      extraType: extra,
      wicketType: wicket,
      dismissedPlayerId: dismissed,
      fielderId: fielder,
      notes: notes,
    ));
  }

  MatchState newBatter(String id, {bool toStrike = true}) {
    return _apply(BatterChanged(
      clientEventId: _id(),
      incomingBatterId: id,
      toStrike: toStrike,
    ));
  }

  MatchState newBowler(String id) {
    return _apply(BowlerChanged(clientEventId: _id(), bowlerId: id));
  }

  MatchState endInnings(InningsEndReason reason) {
    return _apply(InningsEnded(clientEventId: _id(), reason: reason));
  }

  MatchState completeMatch() {
    return _apply(MatchCompleted(clientEventId: _id()));
  }

  InningsState get innings => state.currentInnings!;
}
