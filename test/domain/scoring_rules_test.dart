import 'package:cricket_scorer/domain/cricket/cricket.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScoringRules.isLegalDelivery', () {
    test('wide and no-ball are not legal', () {
      expect(ScoringRules.isLegalDelivery(ExtraType.wide), isFalse);
      expect(ScoringRules.isLegalDelivery(ExtraType.noBall), isFalse);
    });

    test('byes, leg-byes, penalty and normal balls are legal', () {
      expect(ScoringRules.isLegalDelivery(ExtraType.bye), isTrue);
      expect(ScoringRules.isLegalDelivery(ExtraType.legBye), isTrue);
      expect(ScoringRules.isLegalDelivery(ExtraType.penalty), isTrue);
      expect(ScoringRules.isLegalDelivery(null), isTrue);
    });
  });

  group('ScoringRules.runsChargedToBowler', () {
    test('runs off bat are charged', () {
      expect(
        ScoringRules.runsChargedToBowler(
            runsOffBat: 4, extras: 0, extraType: null),
        4,
      );
    });

    test('wide and no-ball runs are charged', () {
      expect(
        ScoringRules.runsChargedToBowler(
            runsOffBat: 0, extras: 2, extraType: ExtraType.wide),
        2,
      );
      expect(
        ScoringRules.runsChargedToBowler(
            runsOffBat: 2, extras: 1, extraType: ExtraType.noBall),
        3,
      );
    });

    test('byes, leg-byes and penalties are not charged to the bowler', () {
      expect(
        ScoringRules.runsChargedToBowler(
            runsOffBat: 0, extras: 4, extraType: ExtraType.bye),
        0,
      );
      expect(
        ScoringRules.runsChargedToBowler(
            runsOffBat: 0, extras: 2, extraType: ExtraType.legBye),
        0,
      );
      expect(
        ScoringRules.runsChargedToBowler(
            runsOffBat: 0, extras: 5, extraType: ExtraType.penalty),
        0,
      );
    });
  });

  group('ScoringRules.physicalRunsRun (strike rotation basis)', () {
    test('normal runs', () {
      expect(
        ScoringRules.physicalRunsRun(
            runsOffBat: 3, extras: 0, extraType: null),
        3,
      );
    });

    test('wide subtracts the single penalty run', () {
      expect(
        ScoringRules.physicalRunsRun(
            runsOffBat: 0, extras: 1, extraType: ExtraType.wide),
        0,
      );
      expect(
        ScoringRules.physicalRunsRun(
            runsOffBat: 0, extras: 2, extraType: ExtraType.wide),
        1,
      );
    });

    test('byes/leg-byes count all run', () {
      expect(
        ScoringRules.physicalRunsRun(
            runsOffBat: 0, extras: 1, extraType: ExtraType.bye),
        1,
      );
    });

    test('penalty is never run', () {
      expect(
        ScoringRules.physicalRunsRun(
            runsOffBat: 0, extras: 5, extraType: ExtraType.penalty),
        0,
      );
    });
  });

  group('ScoringRules.bowlerCreditedForWicket', () {
    test('credited dismissals', () {
      for (final w in [
        WicketType.bowled,
        WicketType.caught,
        WicketType.lbw,
        WicketType.stumped,
        WicketType.hitWicket,
      ]) {
        expect(ScoringRules.bowlerCreditedForWicket(w), isTrue, reason: '$w');
      }
    });

    test('not credited dismissals', () {
      for (final w in [
        WicketType.runOut,
        WicketType.retiredHurt,
        WicketType.retiredOut,
        WicketType.obstructingField,
        WicketType.handledBall,
        WicketType.timedOut,
      ]) {
        expect(ScoringRules.bowlerCreditedForWicket(w), isFalse, reason: '$w');
      }
    });
  });

  group('ScoringRules overs formatting and rates', () {
    test('oversString', () {
      expect(ScoringRules.oversString(0), '0.0');
      expect(ScoringRules.oversString(6), '1.0');
      expect(ScoringRules.oversString(13), '2.1');
    });

    test('runRate', () {
      expect(ScoringRules.runRate(runs: 6, legalBalls: 6), closeTo(6.0, 1e-9));
      expect(ScoringRules.runRate(runs: 0, legalBalls: 0), 0);
    });

    test('requiredRunRate', () {
      expect(
        ScoringRules.requiredRunRate(
            target: 61, currentRuns: 0, legalBallsRemaining: 60),
        closeTo(6.1, 1e-9),
      );
      expect(
        ScoringRules.requiredRunRate(
            target: 10, currentRuns: 10, legalBallsRemaining: 6),
        0,
      );
      expect(
        ScoringRules.requiredRunRate(
            target: 10, currentRuns: 5, legalBallsRemaining: 0),
        isNull,
      );
    });
  });
}
