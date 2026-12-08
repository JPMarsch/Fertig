import 'package:fertig/logic/scoring.dart';
import 'package:fertig/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 8, 12);

  GoalScore score({int? rank, int count = 5, int days = 0}) => GoalScore.compute(
        rank: rank,
        rankedCount: count,
        createdAt: now.subtract(Duration(days: days)),
        now: now,
      );

  group('GoalScore', () {
    test('Platz 1, heute eingetragen = volle Rangpunkte, keine Alterspunkte', () {
      final s = score(rank: 1);
      expect(s.rankPart, GoalScore.rankPoints);
      expect(s.agePart, 0);
      expect(s.total, 65);
    });

    test('höherer Rang gibt mehr Punkte', () {
      expect(score(rank: 1).total, greaterThan(score(rank: 2).total));
      expect(score(rank: 2).total, greaterThan(score(rank: 5).total));
      expect(score(rank: 5).total, greaterThan(0));
    });

    test('Alter steigt, sättigt aber bei den Alterspunkten', () {
      expect(score(rank: 3, days: 7).total, greaterThan(score(rank: 3).total));
      expect(score(rank: 3, days: 30).total, greaterThan(score(rank: 3, days: 7).total));
      final veryOld = score(rank: 5, days: 3650);
      expect(veryOld.agePart, closeTo(GoalScore.agePoints, 0.01));
      expect(veryOld.total, lessThanOrEqualTo(100));
    });

    test('lang liegendes Ziel kann ein frisches, höher gerangtes überholen', () {
      expect(score(rank: 2, days: 60).total, greaterThan(score(rank: 1).total));
    });

    test('nicht eingeordnet = Mitte der Rangpunkte', () {
      expect(score().rankPart, GoalScore.rankPoints / 2);
    });

    test('einziges Ziel bekommt volle Rangpunkte', () {
      expect(score(rank: 1, count: 1).rankPart, GoalScore.rankPoints);
    });

    test('Score bleibt im Bereich 0–100', () {
      expect(score(rank: 1, days: 100000).total, 100);
      expect(score(rank: 1, days: -5).agePart, 0);
    });
  });

  test('AppState.goalsByScore sortiert nach Score', () {
    var clock = DateTime(2026, 10, 1);
    final state = AppState(clock: () => clock);
    final old = state.addGoal('Alt');
    clock = DateTime(2026, 12, 8);
    final fresh = state.addGoal('Frisch');
    state.setPriority([fresh.id, old.id]);
    // "Alt" wartet seit über 2 Monaten und überholt das frische Ziel auf Platz 1.
    expect(state.goalsByScore.map((g) => g.title), ['Alt', 'Frisch']);
    expect(state.rankedGoals.map((g) => g.title), ['Frisch', 'Alt']);
  });
}
