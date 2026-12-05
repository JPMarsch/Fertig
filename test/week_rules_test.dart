import 'package:fertig/logic/format.dart';
import 'package:fertig/logic/week_rules.dart';
import 'package:fertig/models/goal.dart';
import 'package:fertig/models/week_plan.dart';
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

  group('Wochenplan', () {
    test('nur für zukünftige Wochen änderbar', () {
      final now = DateTime(2026, 12, 5);
      expect(canEditPlan(DateTime(2026, 11, 30), now), isFalse); // laufende Woche
      expect(canEditPlan(DateTime(2026, 11, 23), now), isFalse); // vergangen
      expect(canEditPlan(DateTime(2026, 12, 7), now), isTrue); // nächste Woche
    });

    test('Plan wird am Montag gesperrt', () {
      var now = DateTime(2026, 12, 6, 22); // Sonntagabend
      final state = AppState(clock: () => now);
      final g = state.addGoal('Buch schreiben', subtasks: ['Kapitel 1']);
      final next = state.upcomingWeekStart;
      state.togglePlanItem(next, PlanItem(goalId: g.id, subtaskId: g.subtasks.first.id));
      expect(state.planFor(next)!.items, hasLength(1));

      now = DateTime(2026, 12, 7, 0, 1); // Montag
      expect(state.currentWeekStart, next);
      expect(() => state.togglePlanItem(next, PlanItem(goalId: g.id)), throwsStateError);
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
