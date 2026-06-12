/// A partnership between two batters. The engine opens a new partnership when
/// the innings starts and whenever a new batter joins after a wicket, and
/// closes the active one when a wicket falls.
class Partnership {
  const Partnership({
    required this.batterAId,
    required this.batterBId,
    this.runs = 0,
    this.balls = 0,
    this.isUnbeaten = true,
    this.wicketNumber,
  });

  final String batterAId;
  final String batterBId;
  final int runs;

  /// Legal balls faced during the partnership.
  final int balls;

  /// Whether the partnership is still ongoing (not yet broken by a wicket).
  final bool isUnbeaten;

  /// Which wicket this partnership was for (1 = opening partnership). Filled in
  /// when the partnership ends.
  final int? wicketNumber;

  Partnership copyWith({
    int? runs,
    int? balls,
    bool? isUnbeaten,
    int? wicketNumber,
    String? batterAId,
    String? batterBId,
  }) {
    return Partnership(
      batterAId: batterAId ?? this.batterAId,
      batterBId: batterBId ?? this.batterBId,
      runs: runs ?? this.runs,
      balls: balls ?? this.balls,
      isUnbeaten: isUnbeaten ?? this.isUnbeaten,
      wicketNumber: wicketNumber ?? this.wicketNumber,
    );
  }
}
