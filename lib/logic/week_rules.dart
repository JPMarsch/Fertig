import '../models/goal.dart';

/// Wochenziel: eine Woche ist geschafft, wenn in ihr
/// mindestens [goalsNeeded] ganzes Langzeitziel ODER
/// mindestens [subtasksNeeded] verschiedene Unterpunkte abgeschlossen wurden.
const int goalsNeeded = 1;
const int subtasksNeeded = 3;

/// Montag 00:00 der Woche, in der [date] liegt (lokale Zeit).
DateTime weekStartOf(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday));
}

DateTime nextWeekStart(DateTime now) {
  final start = weekStartOf(now);
  return DateTime(start.year, start.month, start.day + 7);
}

DateTime previousWeekStart(DateTime weekStart) =>
    DateTime(weekStart.year, weekStart.month, weekStart.day - 7);

/// Liegt [moment] in der Woche, die am [weekStart] beginnt?
bool isInWeek(DateTime moment, DateTime weekStart) {
  final end = DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
  return !moment.isBefore(weekStart) && moment.isBefore(end);
}

/// Ein Wochenplan darf nur für Wochen festgelegt/geändert werden,
/// die noch nicht begonnen haben.
bool canEditPlan(DateTime weekStart, DateTime now) =>
    weekStart.isAfter(weekStartOf(now));

/// Abschlüsse dürfen nur in derselben Woche rückgängig gemacht werden,
/// damit vergangene Wochen nicht nachträglich verändert werden.
bool canUndoCompletion(DateTime completedAt, DateTime now) =>
    isInWeek(completedAt, weekStartOf(now));

class WeekResult {
  const WeekResult({
    required this.weekStart,
    required this.completedGoals,
    required this.completedSubtasks,
  });

  final DateTime weekStart;
  final List<Goal> completedGoals;

  /// Paare aus (Ziel, Unterpunkt), die in der Woche abgeschlossen wurden.
  final List<(Goal, Subtask)> completedSubtasks;

  bool get isSuccess =>
      completedGoals.length >= goalsNeeded ||
      completedSubtasks.length >= subtasksNeeded;

  /// Fortschritt 0..1 – das bessere der beiden Kriterien.
  double get progress {
    if (isSuccess) return 1;
    final g = completedGoals.length / goalsNeeded;
    final s = completedSubtasks.length / subtasksNeeded;
    return g > s ? g : s;
  }
}

WeekResult evaluateWeek(List<Goal> goals, DateTime weekStart) {
  final doneGoals = <Goal>[];
  final doneSubtasks = <(Goal, Subtask)>[];
  for (final goal in goals) {
    final gDone = goal.completedAt;
    if (gDone != null && isInWeek(gDone, weekStart)) doneGoals.add(goal);
    for (final sub in goal.subtasks) {
      final sDone = sub.completedAt;
      if (sDone != null && isInWeek(sDone, weekStart)) {
        doneSubtasks.add((goal, sub));
      }
    }
  }
  return WeekResult(
    weekStart: weekStart,
    completedGoals: doneGoals,
    completedSubtasks: doneSubtasks,
  );
}

/// Anzahl aufeinanderfolgender geschaffter Wochen bis heute.
/// Die laufende Woche zählt mit, sobald sie geschafft ist; ist sie noch offen,
/// bricht sie die Serie nicht ab.
int currentStreak(List<Goal> goals, DateTime now, {DateTime? since}) {
  var week = weekStartOf(now);
  var streak = 0;
  if (evaluateWeek(goals, week).isSuccess) streak++;
  final first = since == null ? null : weekStartOf(since);
  week = previousWeekStart(week);
  while (first == null || !week.isBefore(first)) {
    if (!evaluateWeek(goals, week).isSuccess) break;
    streak++;
    week = previousWeekStart(week);
  }
  return streak;
}
