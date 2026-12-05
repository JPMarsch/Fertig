import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/week_rules.dart';
import '../models/goal.dart';
import '../models/week_plan.dart';

typedef Clock = DateTime Function();

class AppState extends ChangeNotifier {
  AppState({Clock? clock}) : clock = clock ?? DateTime.now;

  static const _storageKey = 'fertig.data.v1';

  final Clock clock;
  final List<Goal> _goals = [];
  final Map<DateTime, WeekPlan> _plans = {};
  SharedPreferences? _prefs;

  DateTime get now => clock();
  List<Goal> get goals => List.unmodifiable(_goals);
  List<Goal> get openGoals => _goals.where((g) => !g.isDone).toList();
  List<Goal> get doneGoals => _goals.where((g) => g.isDone).toList()
    ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

  DateTime get currentWeekStart => weekStartOf(now);
  DateTime get upcomingWeekStart => nextWeekStart(now);

  WeekPlan? planFor(DateTime weekStart) => _plans[weekStart];
  WeekResult get currentWeek => evaluateWeek(_goals, currentWeekStart);
  WeekResult resultFor(DateTime weekStart) => evaluateWeek(_goals, weekStart);

  DateTime? get firstActivity {
    if (_goals.isEmpty) return null;
    return _goals.map((g) => g.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
  }

  int get streak => currentStreak(_goals, now, since: firstActivity);

  /// Alle vergangenen Wochen seit dem ersten Ziel, neueste zuerst.
  List<WeekResult> get pastWeeks {
    final first = firstActivity;
    if (first == null) return [];
    final firstWeek = weekStartOf(first);
    final result = <WeekResult>[];
    var week = previousWeekStart(currentWeekStart);
    while (!week.isBefore(firstWeek)) {
      result.add(evaluateWeek(_goals, week));
      week = previousWeekStart(week);
    }
    return result;
  }

  Goal? goalById(String id) {
    for (final g in _goals) {
      if (g.id == id) return g;
    }
    return null;
  }

  Subtask? subtaskById(Goal goal, String id) {
    for (final s in goal.subtasks) {
      if (s.id == id) return s;
    }
    return null;
  }

  // ---------------------------------------------------------------- Laden

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw != null) {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _goals
        ..clear()
        ..addAll(((data['goals'] as List?) ?? [])
            .map((e) => Goal.fromJson(e as Map<String, dynamic>)));
      _plans.clear();
      for (final e in (data['plans'] as List?) ?? []) {
        final plan = WeekPlan.fromJson(e as Map<String, dynamic>);
        _plans[plan.weekStart] = plan;
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'goals': _goals.map((g) => g.toJson()).toList(),
        'plans': _plans.values.map((p) => p.toJson()).toList(),
      }),
    );
  }

  String _newId() =>
      '${now.microsecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1 << 20).toRadixString(36)}';

  // ---------------------------------------------------------------- Ziele

  Goal addGoal(String title, {String note = '', List<String> subtasks = const []}) {
    final goal = Goal(
      id: _newId(),
      title: title.trim(),
      note: note.trim(),
      createdAt: now,
      subtasks: [
        for (final s in subtasks)
          if (s.trim().isNotEmpty) Subtask(id: _newId(), title: s.trim()),
      ],
    );
    _goals.add(goal);
    _save();
    return goal;
  }

  void updateGoal(Goal goal, {required String title, required String note}) {
    goal
      ..title = title.trim()
      ..note = note.trim();
    _save();
  }

  void deleteGoal(Goal goal) {
    _goals.remove(goal);
    // Aus noch änderbaren Plänen entfernen; gesperrte Pläne bleiben unverändert
    // (Einträge zu gelöschten Zielen werden dort einfach ausgeblendet).
    for (final plan in _plans.values) {
      if (canEditPlan(plan.weekStart, now)) {
        plan.items.removeWhere((i) => i.goalId == goal.id);
      }
    }
    _save();
  }

  void addSubtask(Goal goal, String title) {
    if (title.trim().isEmpty) return;
    goal.subtasks.add(Subtask(id: _newId(), title: title.trim()));
    _save();
  }

  void renameSubtask(Subtask sub, String title) {
    if (title.trim().isEmpty) return;
    sub.title = title.trim();
    _save();
  }

  void deleteSubtask(Goal goal, Subtask sub) {
    goal.subtasks.remove(sub);
    for (final plan in _plans.values) {
      if (canEditPlan(plan.weekStart, now)) {
        plan.items.removeWhere((i) => i.subtaskId == sub.id);
      }
    }
    _save();
  }

  // ---------------------------------------------------------------- Abschließen

  void completeGoal(Goal goal) {
    if (goal.isDone) return;
    goal.completedAt = now;
    _save();
  }

  void completeSubtask(Subtask sub) {
    if (sub.isDone) return;
    sub.completedAt = now;
    _save();
  }

  bool canUndo(DateTime? completedAt) =>
      completedAt != null && canUndoCompletion(completedAt, now);

  /// Gibt false zurück, wenn der Abschluss aus einer vergangenen Woche stammt.
  bool reopenGoal(Goal goal) {
    if (!canUndo(goal.completedAt)) return false;
    goal.completedAt = null;
    _save();
    return true;
  }

  bool reopenSubtask(Subtask sub) {
    if (!canUndo(sub.completedAt)) return false;
    sub.completedAt = null;
    _save();
    return true;
  }

  // ---------------------------------------------------------------- Wochenplan

  bool canEditPlanFor(DateTime weekStart) => canEditPlan(weekStart, now);

  bool isPlanned(DateTime weekStart, PlanItem item) =>
      _plans[weekStart]?.items.contains(item) ?? false;

  /// Schaltet einen Eintrag im Plan der angegebenen Woche um.
  /// Wirft [StateError], wenn die Woche bereits begonnen hat.
  void togglePlanItem(DateTime weekStart, PlanItem item) {
    if (!canEditPlanFor(weekStart)) {
      throw StateError('Der Plan für eine laufende oder vergangene Woche ist gesperrt.');
    }
    final plan = _plans.putIfAbsent(weekStart, () => WeekPlan(weekStart: weekStart));
    if (!plan.items.remove(item)) plan.items.add(item);
    if (plan.items.isEmpty) _plans.remove(weekStart);
    _save();
  }
}
