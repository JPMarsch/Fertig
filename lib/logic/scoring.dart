import 'dart:math' as math;

/// Wichtigkeits-Score (0–100) eines offenen Ziels.
///
/// Er setzt sich aus zwei Teilen zusammen:
/// - **Rang** (bis [rankPoints] Punkte): Platz 1 bekommt alle Punkte, nach
///   hinten wird es linear weniger. Nicht eingeordnete Ziele landen in der Mitte.
/// - **Alter** (bis [agePoints] Punkte): je länger ein Ziel schon eingetragen
///   ist, desto dringender wird es. Die Kurve sättigt sich
///   (1 − e^(−Tage/[ageScaleDays])), damit alte Ziele nicht ins Unendliche wachsen:
///   nach 1 Woche ≈ 28 %, nach 3 Wochen ≈ 63 %, nach 6 Wochen ≈ 86 % der Alterspunkte.
///
/// So rutscht ein Ziel, das schon lange liegen bleibt, langsam nach oben –
/// auch wenn es in der Rangliste etwas weiter hinten steht.
class GoalScore {
  const GoalScore({required this.rankPart, required this.agePart, required this.ageDays});

  static const rankPoints = 65.0;
  static const agePoints = 35.0;
  static const ageScaleDays = 21.0;

  /// Punkte aus dem Rang (0–[rankPoints]).
  final double rankPart;

  /// Punkte aus der Dauer seit dem Eintragen (0–[agePoints]).
  final double agePart;

  /// Ganze Tage seit dem Eintragen.
  final int ageDays;

  int get total => (rankPart + agePart).round().clamp(0, 100);

  /// Grobe Stufe für die Darstellung.
  ScoreLevel get level => switch (total) {
        >= 75 => ScoreLevel.hot,
        >= 50 => ScoreLevel.high,
        >= 25 => ScoreLevel.medium,
        _ => ScoreLevel.low,
      };

  /// [rank] ist 1-basiert (1 = wichtigstes) oder null, wenn nicht eingeordnet.
  /// [rankedCount] ist die Anzahl eingeordneter offener Ziele.
  factory GoalScore.compute({
    required int? rank,
    required int rankedCount,
    required DateTime createdAt,
    required DateTime now,
  }) {
    final double rankFactor;
    if (rank == null || rankedCount <= 0) {
      rankFactor = 0.5;
    } else if (rankedCount == 1) {
      rankFactor = 1;
    } else {
      // Platz 1 -> 1.0, letzter Platz -> 1/n (nie ganz 0).
      rankFactor = 1 - (rank - 1) / rankedCount;
    }

    final minutes = now.difference(createdAt).inMinutes;
    final days = math.max(0, minutes) / (60 * 24);
    final ageFactor = 1 - math.exp(-days / ageScaleDays);

    return GoalScore(
      rankPart: rankPoints * rankFactor.clamp(0, 1),
      agePart: agePoints * ageFactor,
      ageDays: days.floor(),
    );
  }
}

enum ScoreLevel { low, medium, high, hot }
