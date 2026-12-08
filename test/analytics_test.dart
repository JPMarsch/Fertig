import 'package:fertig/logic/analytics.dart';
import 'package:fertig/models/goal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 9, 12); // Mittwoch
  DateTime daysAgo(num d) => now.subtract(Duration(hours: (d * 24).round()));

  group('Summary', () {
    test('Median, Mittelwert, Quantile', () {
      const s = Summary([1, 2, 3, 4, 10]);
      expect(s.n, 5);
      expect(s.median, 3);
      expect(s.mean, 4);
      expect(s.p90, closeTo(7.6, 1e-9)); // 4 + 0.6 * (10 - 4)
      expect(s.max, 10);
    });

    test('gerade Anzahl interpoliert den Median', () {
      expect(const Summary([2, 4, 6, 8]).median, 5);
    });

    test('leer -> null', () {
      const s = Summary([]);
      expect(s.median, isNull);
      expect(s.mean, isNull);
      expect(formatDays(s.median), '–');
    });
  });

  group('Analytics', () {
    final goals = [
      Goal(
        id: 'a',
        title: 'A',
        categoryId: 'c1',
        createdAt: daysAgo(30),
        subtasks: [
          Subtask(id: 'a1', title: 'a1', createdAt: daysAgo(10), completedAt: daysAgo(8)),
          Subtask(id: 'a2', title: 'a2', completedAt: daysAgo(0.5)), // ohne Anlagedatum
          Subtask(id: 'a3', title: 'a3'),
        ],
      ),
      Goal(
        id: 'b',
        title: 'B',
        createdAt: daysAgo(20),
        completedAt: daysAgo(1),
      ),
      Goal(id: 'c', title: 'C', categoryId: 'c1', createdAt: daysAgo(3)),
    ];
    final a = Analytics(goals, now);

    test('Liegezeit: Unterpunkt ohne Anlagedatum zählt ab dem Ziel', () {
      final lead = a.completions.map((c) => c.leadDays.round()).toList()..sort();
      expect(lead, [2, 19, 30]); // a1: 2 T, B: 19 T, a2: 29,5 -> 30 T
      expect(a.hasEstimatedStarts, isTrue);
      expect(a.leadTime(goalsOnly: true).n, 1);
      expect(a.leadTime(goalsOnly: false).n, 2);
    });

    test('Histogramm verteilt jeden Abschluss genau einmal', () {
      final h = a.leadHistogram;
      expect(h.fold(0, (n, b) => n + b.count), a.completions.length);
      expect(h.firstWhere((b) => b.label == '< 1 W').count, 1);
      expect(h.firstWhere((b) => b.label == '2–4 W').count, 1);
      expect(h.firstWhere((b) => b.label == '1–3 M').count, 1);
    });

    test('Offene Ziele nach Alter sortiert', () {
      final open = a.openByAge;
      expect(open.map((o) => o.goal.id), ['a', 'c']);
      expect(open.first.days, 30);
      expect(open.first.openSubtasks, 1);
      expect(a.openSubtaskCount, 1);
    });

    test('Kategorien inkl. „ohne“', () {
      final cats = a.byCategory(['c1', 'leer']);
      expect(cats.map((c) => c.categoryId), ['c1', null]); // leere Kategorie fehlt
      final c1 = cats.first;
      expect(c1.openGoals, 2);
      expect(c1.done, 2);
      expect(c1.oldestOpenDays, 30);
      expect(cats.last.done, 1);
      expect(cats.last.oldestOpenDays, isNull);
    });

    test('Wochen: älteste zuerst, laufende Woche zuletzt', () {
      final w = a.weeks();
      expect(w.last.isCurrent, isTrue);
      expect(w.length, 5); // erstes Ziel vor 30 Tagen -> 5 Kalenderwochen
      expect(w.fold(0, (n, x) => n + x.total), 3);
    });

    test('Wochentage', () {
      final d = a.byWeekday;
      expect(d.fold(0, (n, x) => n + x), 3);
    });
  });
}
