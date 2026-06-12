/// Barrel file for the pure-Dart cricket domain layer.
///
/// Import this single file to access the scoring engine, entities, events,
/// value objects and read-model builders.
library;

export 'entities/batter_innings.dart';
export 'entities/bowler_innings.dart';
export 'entities/delivery_record.dart';
export 'entities/fall_of_wicket.dart';
export 'entities/innings_state.dart';
export 'entities/match_state.dart';
export 'entities/partnership.dart';
export 'events/scoring_event.dart';
export 'rules/scoring_rules.dart';
export 'score_calculator.dart';
export 'scorecard_builder.dart';
export 'scoring_engine.dart';
export 'services/live_score.dart';
export 'services/scorecard.dart';
export 'value_objects/enums.dart';
