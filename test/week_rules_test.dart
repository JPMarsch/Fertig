import 'package:fertig/logic/format.dart';
import 'package:fertig/logic/ranking.dart';
import 'package:fertig/logic/week_rules.dart';
import 'package:fertig/models/goal.dart';
import 'package:fertig/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Wochengrenzen', () {
    test('Woche beginnt am Montag 00:00', () {
      // Sa, 05.12.2026 -> Mo, 30.11.2026
      expect(weekStartOf(DateTime(2026, 12, 5, 15)), DateTime(2026, 11, 30));
      expect(weekStartOf(DateTime(2026, 11, 30)), DateTime(2026, 11, 30));
      expect(weekStartOf(DateTime(2026, 12, 6, 23, 59)), DateTime(2026, 11, 30));
      expect(nextWeekStart(DateTime(2026, 12, 5)), DateTime(2026, 12, 7));
    });

    test('ISO-Kalenderwoche', () {
      expect(isoWeekNumber(DateTime(2026, 11, 30)), 49);
      expect(isoWeekNumber(DateTime(2027, 1, 1)), 53);
    });
  });

  group('Wochenziel: 1 Ziel ODER 3 Unterpunkte', () {
    final week = DateTime(2026, 11, 30);
    final inWeek = DateTime(2026, 12, 2);
    final lastWeek = DateTime(2026, 11, 25);

    Goal goal({DateTime? done, List<DateTime?> subs = const []}) => Goal(
          id: 'g',
          title: 'Ziel',
          createdAt: DateTime(2026, 1, 1),
          completedAt: done,
          subtasks: [
            for (var i = 0; i < subs.length; i++)
              Subtask(id: 's$i', title: 'S$i', completedAt: subs[i]),
          ],
        );

    test('nichts erledigt -> nicht geschafft', () {
      expect(evaluateWeek([goal()], week).isSuccess, isFalse);
    });

    test('ein ganzes Ziel reicht', () {
      expect(evaluateWeek([goal(done: inWeek)], week).isSuccess, isTrue);
    });

    test('2 Unterpunkte reichen nicht, 3 schon', () {
      expect(evaluateWeek([goal(subs: [inWeek, inWeek, null])], week).isSuccess, isFalse);
      expect(evaluateWeek([goal(subs: [inWeek, inWeek, inWeek])], week).isSuccess, isTrue);
    });

    test('Abschlüsse aus der Vorwoche zählen nicht', () {
      final r = evaluateWeek([goal(done: lastWeek, subs: [lastWeek, lastWeek, lastWeek])], week);
      expect(r.isSuccess, isFalse);
    });
  });

  group('Priorisierung per Swipe', () {
    /// Simuliert Swipes anhand einer "wahren" Reihenfolge.
    List<String> rank(List<String> truth, {List<String> start = const []}) {
      final toRank = truth.where((t) => !start.contains(t)).toList()..shuffle();
      final s = RankingSession(ranked: start, toRank: toRank);
      var swipes = 0;
      while (!s.isDone) {
        s.answer(higher: truth.indexOf(s.current!) < truth.indexOf(s.opponent!));
        swipes++;
      }
      // binäre Suche: höchstens ceil(log2(n)) Swipes pro Ziel
      expect(swipes, lessThanOrEqualTo(toRank.length * 4));
      return s.ranked;
    }

    test('ordnet alle Ziele korrekt ein', () {
      final truth = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'];
      for (var i = 0; i < 20; i++) {
        expect(rank(truth), truth);
      }
    });

    test('fügt neue Ziele in bestehende Rangliste ein', () {
      expect(rank(['a', 'b', 'c', 'd'], start: ['a', 'c', 'd']), ['a', 'b', 'c', 'd']);
    });

    test('erstes Ziel braucht keinen Swipe', () {
      final s = RankingSession(ranked: [], toRank: ['x', 'y']);
      expect(s.current, 'y');
      expect(s.opponent, 'x');
      s.answer(higher: true);
      expect(s.isDone, isTrue);
      expect(s.ranked, ['y', 'x']);
    });

    test('Rangliste in AppState: offene, sortierte und neue Ziele', () {
      final state = AppState(clock: () => DateTime(2026, 12, 2));
      final a = state.addGoal('A');
      final b = state.addGoal('B');
      final c = state.addGoal('C');
      state.setPriority([b.id, a.id]);
      expect(state.rankedGoals, [b, a]);
      expect(state.unrankedGoals, [c]);
      expect(state.openGoals, [b, a, c]);
      expect(state.rankOf(a), 2);
      state.completeGoal(b);
      expect(state.rankOf(a), 1);
      state.moveRanked(0, 0);
      state.deleteGoal(a);
      expect(state.rankedGoals, isEmpty);
    });
  });

  group('Kategorien', () {
    test('Löschen einer Kategorie behält die Ziele', () {
      final state = AppState(clock: () => DateTime(2026, 12, 2));
      final cat = state.addCategory('Gesundheit', 0xFF2E8B6E);
      final g = state.addGoal('Marathon', categoryId: cat.id);
      expect(state.categoryOf(g), cat);
      state.deleteCategory(cat);
      expect(state.goals, [g]);
      expect(g.categoryId, isNull);
    });
  });

  group('Rückgängig & Serie', () {
    test('Abschluss nur in derselben Woche rückgängig', () {
      var now = DateTime(2026, 12, 2);
      final state = AppState(clock: () => now);
      final g = state.addGoal('Ziel', subtasks: ['a']);
      state.completeSubtask(g.subtasks.first);
      expect(state.reopenSubtask(g.subtasks.first), isTrue);
      state.completeSubtask(g.subtasks.first);
      now = DateTime(2026, 12, 8);
      expect(state.reopenSubtask(g.subtasks.first), isFalse);
      expect(g.subtasks.first.isDone, isTrue);
    });

    test('Serie zählt aufeinanderfolgende Wochen, offene laufende Woche bricht nicht ab', () {
      var now = DateTime(2026, 11, 18); // KW 47
      final state = AppState(clock: () => now);
      final g = state.addGoal('Ziel', subtasks: ['a', 'b', 'c', 'd']);
      final b = state.addGoal('Kleines Ziel');
      for (final s in g.subtasks.take(3)) {
        state.completeSubtask(s);
      }
      now = DateTime(2026, 11, 25); // KW 48
      state.completeGoal(b);
      now = DateTime(2026, 12, 2); // KW 49, noch nichts erledigt
      expect(state.streak, 2);
      state.completeSubtask(g.subtasks[3]);
      expect(state.streak, 2); // 1 Unterpunkt reicht noch nicht
    });
  });
}
