import 'dart:math' as math;

import '../models/goal.dart';
import 'week_rules.dart';

/// Ein abgeschlossener Eintrag (ganzes Ziel oder Unterpunkt) mit Liegezeit.
class Completion {
  const Completion({
    required this.title,
    required this.goal,
    required this.isGoal,
    required this.createdAt,
    required this.completedAt,
    required this.estimatedStart,
  });

  final String title;
  final Goal goal;
  final bool isGoal;
  final DateTime createdAt;
  final DateTime completedAt;

  /// true, wenn das Anlagedatum fehlte und das des Ziels verwendet wurde.
  final bool estimatedStart;

  /// Liegezeit in Tagen (Anlage -> Abschluss).
  double get leadDays =>
      math.max(0, completedAt.difference(createdAt).inMinutes) / (60 * 24);
}

/// Kennzahlen einer Stichprobe (in Tagen).
class Summary {
  const Summary(this.values);

  final List<double> values;

  int get n => values.length;
  bool get isEmpty => values.isEmpty;

  List<double> get _sorted => List.of(values)..sort();

  double? get mean => isEmpty ? null : values.reduce((a, b) => a + b) / n;

  double? get median => quantile(0.5);

  double? get p90 => quantile(0.9);

  double? get max => isEmpty ? null : _sorted.last;

  /// Quantil mit linearer Interpolation (wie Excel QUANTILE.INC / numpy default).
  double? quantile(double q) {
    if (isEmpty) return null;
    final s = _sorted;
    final pos = (s.length - 1) * q;
    final lo = pos.floor();
    final hi = pos.ceil();
    return s[lo] + (s[hi] - s[lo]) * (pos - lo);
  }
}

/// Ein Balken im Liegezeit-Histogramm.
class Bucket {
  const Bucket(this.label, this.fromDays, this.toDays, this.count);

  final String label;
  final double fromDays;
  final double toDays; // exklusiv, double.infinity = offen
  final int count;
}

/// Woche im Verlauf.
class WeekStat {
  const WeekStat({
    required this.weekStart,
    required this.goals,
    required this.subtasks,
    required this.success,
    required this.isCurrent,
  });

  final DateTime weekStart;
  final int goals;
  final int subtasks;
  final bool success;
  final bool isCurrent;

  int get total => goals + subtasks;
}

/// Kennzahlen je Kategorie.
class CategoryStat {
  const CategoryStat({
    required this.categoryId,
    required this.openGoals,
    required this.openSubtasks,
    required this.done,
    required this.lead,
    required this.oldestOpenDays,
  });

  /// null = ohne Kategorie.
  final String? categoryId;
  final int openGoals;
  final int openSubtasks;
  final int done;
  final Summary lead;
  final int? oldestOpenDays;
}

/// Ein offenes Ziel und wie lange es schon liegt.
class OpenAge {
  const OpenAge(this.goal, this.days, this.openSubtasks);

  final Goal goal;
  final int days;
  final int openSubtasks;
}

/// Alle Auswertungen für den Analyse-Tab. Reine Funktionen, gut testbar.
class Analytics {
  Analytics(this.goals, this.now);

  final List<Goal> goals;
  final DateTime now;

  static const bucketEdges = <(String, double, double)>[
    ('< 1 W', 0, 7),
    ('1–2 W', 7, 14),
    ('2–4 W', 14, 28),
    ('1–3 M', 28, 91),
    ('> 3 M', 91, double.infinity),
  ];

  late final List<Completion> completions = [
    for (final g in goals) ...[
      if (g.completedAt != null)
        Completion(
          title: g.title,
          goal: g,
          isGoal: true,
          createdAt: g.createdAt,
          completedAt: g.completedAt!,
          estimatedStart: false,
        ),
      for (final s in g.subtasks)
        if (s.completedAt != null)
          Completion(
            title: s.title,
            goal: g,
            isGoal: false,
            createdAt: s.createdAt ?? g.createdAt,
            completedAt: s.completedAt!,
            estimatedStart: s.createdAt == null,
          ),
    ],
  ];

  Summary leadTime({bool? goalsOnly}) => Summary([
        for (final c in completions)
          if (goalsOnly == null || c.isGoal == goalsOnly) c.leadDays,
      ]);

  bool get hasEstimatedStarts => completions.any((c) => c.estimatedStart);

  List<Bucket> get leadHistogram => [
        for (final (label, from, to) in bucketEdges)
          Bucket(
            label,
            from,
            to,
            completions.where((c) => c.leadDays >= from && c.leadDays < to).length,
          ),
      ];

  /// Die letzten [count] Wochen inkl. der laufenden, älteste zuerst.
  /// Beginnt frühestens mit der Woche des ersten Ziels.
  List<WeekStat> weeks({int count = 12}) {
    final current = weekStartOf(now);
    final first = goals.isEmpty
        ? current
        : weekStartOf(goals.map((g) => g.createdAt).reduce((a, b) => a.isBefore(b) ? a : b));
    final result = <WeekStat>[];
    var w = current;
    while (result.length < count && !w.isBefore(first)) {
      final r = evaluateWeek(goals, w);
      result.add(WeekStat(
        weekStart: w,
        goals: r.completedGoals.length,
        subtasks: r.completedSubtasks.length,
        success: r.isSuccess,
        isCurrent: w == current,
      ));
      w = previousWeekStart(w);
    }
    return result.reversed.toList();
  }

  /// Abschlüsse je Wochentag, Index 0 = Montag.
  List<int> get byWeekday {
    final counts = List.filled(7, 0);
    for (final c in completions) {
      counts[c.completedAt.weekday - 1]++;
    }
    return counts;
  }

  /// Offene Ziele, am längsten liegende zuerst.
  List<OpenAge> get openByAge => [
        for (final g in goals)
          if (!g.isDone)
            OpenAge(
              g,
              math.max(0, now.difference(g.createdAt).inDays),
              g.subtasks.where((s) => !s.isDone).length,
            ),
      ]..sort((a, b) => b.days.compareTo(a.days));

  int get openSubtaskCount =>
      goals.where((g) => !g.isDone).fold(0, (n, g) => n + g.subtasks.where((s) => !s.isDone).length);

  /// Kennzahlen je Kategorie (in der Reihenfolge von [categoryIds], „ohne“ zuletzt).
  List<CategoryStat> byCategory(List<String> categoryIds) {
    final ids = <String?>[...categoryIds, null];
    final result = <CategoryStat>[];
    for (final id in ids) {
      final inCat = goals.where((g) => g.categoryId == id).toList();
      if (inCat.isEmpty) continue;
      final open = inCat.where((g) => !g.isDone).toList();
      final done = completions.where((c) => c.goal.categoryId == id).toList();
      result.add(CategoryStat(
        categoryId: id,
        openGoals: open.length,
        openSubtasks: open.fold(0, (n, g) => n + g.subtasks.where((s) => !s.isDone).length),
        done: done.length,
        lead: Summary([for (final c in done) c.leadDays]),
        oldestOpenDays: open.isEmpty
            ? null
            : open.map((g) => math.max(0, now.difference(g.createdAt).inDays)).reduce(math.max),
      ));
    }
    return result;
  }
}

/// Tage kompakt: „< 1 T“, „9 T“, „4 M“.
String formatDays(double? d) {
  if (d == null) return '–';
  if (d < 1) return '< 1 T';
  if (d < 60) return '${d.round()} T';
  return '${(d / 30.4).round()} M';
}
