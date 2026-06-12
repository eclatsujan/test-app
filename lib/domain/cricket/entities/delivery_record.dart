import '../value_objects/enums.dart';

/// A normalised, immutable record of a delivery that has been applied to the
/// innings. This is a read-model used for the "last six balls" display, the
/// over timeline and audit. It is distinct from the [DeliveryRecorded] event,
/// which is the raw input.
class DeliveryRecord {
  const DeliveryRecord({
    required this.clientEventId,
    required this.overNumber,
    required this.ballNumber,
    required this.legalBallNumber,
    required this.strikerId,
    required this.nonStrikerId,
    required this.bowlerId,
    required this.runsOffBat,
    required this.extras,
    required this.isLegalDelivery,
    this.extraType,
    this.wicketType,
    this.dismissedPlayerId,
    this.fielderId,
    this.notes,
  });

  final String clientEventId;

  /// Zero-based over index this ball belongs to.
  final int overNumber;

  /// Position of the ball within the over for display (1-based, counts illegal
  /// deliveries within the current over too).
  final int ballNumber;

  /// The legal-ball count of the innings after this delivery (0 if illegal).
  final int legalBallNumber;

  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;
  final int runsOffBat;
  final int extras;
  final bool isLegalDelivery;
  final ExtraType? extraType;
  final WicketType? wicketType;
  final String? dismissedPlayerId;
  final String? fielderId;
  final String? notes;

  int get totalRuns => runsOffBat + extras;
  bool get isWicket => wicketType != null;

  /// A compact label for the "last six balls" strip, e.g. "4", "W", "1wd", "6".
  String get shortLabel {
    final buffer = StringBuffer();
    if (extraType == ExtraType.wide) {
      buffer.write('${extras}wd');
    } else if (extraType == ExtraType.noBall) {
      buffer.write('${runsOffBat}nb');
    } else if (extraType == ExtraType.bye) {
      buffer.write('${extras}b');
    } else if (extraType == ExtraType.legBye) {
      buffer.write('${extras}lb');
    } else if (extraType == ExtraType.penalty) {
      buffer.write('${extras}pen');
    } else {
      buffer.write('$runsOffBat');
    }
    if (isWicket) buffer.write('+W');
    return buffer.toString();
  }
}
