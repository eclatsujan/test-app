import '../rules/scoring_rules.dart';

/// A bowler's accumulated analysis within a single innings.
class BowlerInnings {
  const BowlerInnings({
    required this.playerId,
    this.legalBalls = 0,
    this.runsConceded = 0,
    this.wickets = 0,
    this.maidens = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.dots = 0,
  });

  final String playerId;
  final int legalBalls;
  final int runsConceded;
  final int wickets;
  final int maidens;
  final int wides;
  final int noBalls;
  final int dots;

  String get oversString => ScoringRules.oversString(legalBalls);

  double get economy =>
      legalBalls == 0 ? 0 : runsConceded / (legalBalls / 6.0);

  BowlerInnings copyWith({
    int? legalBalls,
    int? runsConceded,
    int? wickets,
    int? maidens,
    int? wides,
    int? noBalls,
    int? dots,
  }) {
    return BowlerInnings(
      playerId: playerId,
      legalBalls: legalBalls ?? this.legalBalls,
      runsConceded: runsConceded ?? this.runsConceded,
      wickets: wickets ?? this.wickets,
      maidens: maidens ?? this.maidens,
      wides: wides ?? this.wides,
      noBalls: noBalls ?? this.noBalls,
      dots: dots ?? this.dots,
    );
  }
}
