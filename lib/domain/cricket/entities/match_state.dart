import '../value_objects/enums.dart';
import 'innings_state.dart';

/// The complete immutable state of a match, derived from the event stream.
class MatchState {
  const MatchState({
    required this.matchId,
    required this.teamAId,
    required this.teamBId,
    required this.oversPerInnings,
    this.playersPerSide = 11,
    this.status = MatchStatus.scheduled,
    this.teamAName,
    this.teamBName,
    this.tossWinnerTeamId,
    this.tossDecision,
    this.innings = const [],
    this.currentInningsIndex = -1,
    this.winnerTeamId,
    this.resultSummary,
    this.isTie = false,
    this.isNoResult = false,
  });

  final String matchId;
  final String teamAId;
  final String teamBId;
  final String? teamAName;
  final String? teamBName;
  final int oversPerInnings;

  /// Used to derive the default max wickets per innings (playersPerSide - 1).
  final int playersPerSide;

  final MatchStatus status;
  final String? tossWinnerTeamId;
  final TossDecision? tossDecision;

  final List<InningsState> innings;

  /// Index into [innings] of the innings currently being scored, or -1 if none.
  final int currentInningsIndex;

  final String? winnerTeamId;
  final String? resultSummary;
  final bool isTie;
  final bool isNoResult;

  int get defaultMaxWickets => playersPerSide - 1;

  InningsState? get currentInnings =>
      (currentInningsIndex >= 0 && currentInningsIndex < innings.length)
          ? innings[currentInningsIndex]
          : null;

  InningsState? get firstInnings =>
      innings.isNotEmpty ? innings.first : null;

  bool get isComplete => status == MatchStatus.completed;

  String nameFor(String teamId) {
    if (teamId == teamAId) return teamAName ?? teamAId;
    if (teamId == teamBId) return teamBName ?? teamBId;
    return teamId;
  }

  /// The opponent of [teamId] within this match.
  String opponentOf(String teamId) => teamId == teamAId ? teamBId : teamAId;

  MatchState copyWith({
    MatchStatus? status,
    String? tossWinnerTeamId,
    TossDecision? tossDecision,
    List<InningsState>? innings,
    int? currentInningsIndex,
    String? winnerTeamId,
    String? resultSummary,
    bool? isTie,
    bool? isNoResult,
  }) {
    return MatchState(
      matchId: matchId,
      teamAId: teamAId,
      teamBId: teamBId,
      teamAName: teamAName,
      teamBName: teamBName,
      oversPerInnings: oversPerInnings,
      playersPerSide: playersPerSide,
      status: status ?? this.status,
      tossWinnerTeamId: tossWinnerTeamId ?? this.tossWinnerTeamId,
      tossDecision: tossDecision ?? this.tossDecision,
      innings: innings ?? this.innings,
      currentInningsIndex: currentInningsIndex ?? this.currentInningsIndex,
      winnerTeamId: winnerTeamId ?? this.winnerTeamId,
      resultSummary: resultSummary ?? this.resultSummary,
      isTie: isTie ?? this.isTie,
      isNoResult: isNoResult ?? this.isNoResult,
    );
  }
}
