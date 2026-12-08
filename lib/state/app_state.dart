import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/scoring.dart';
import '../logic/week_rules.dart';
import '../models/category.dart';
import '../models/goal.dart';

typedef Clock = DateTime Function();

class AppState extends ChangeNotifier {
  AppState({Clock? clock}) : clock = clock ?? DateTime.now;

  static const _storageKey = 'fertig.data.v1';

  final Clock clock;
  final List<Goal> _goals = [];
  final List<GoalCategory> _categories = [];

  /// Rangliste der Ziel-IDs, höchste Priorität zuerst.
  final List<String> _priority = [];
  SharedPreferences? _prefs;

  DateTime get now => clock();
  List<Goal> get goals => List.unmodifiable(_goals);
  List<GoalCategory> get categories => List.unmodifiable(_categories);
  List<Goal> get doneGoals => _goals.where((g) => g.isDone).toList()
    ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));

  /// Offene Ziele mit Priorität, wichtigstes zuerst.
  List<Goal> get rankedGoals => [
        for (final id in _priority)
          if (goalById(id) case final g? when !g.isDone) g,
      ];

  /// Offene Ziele, die noch nicht eingeordnet wurden.
  List<Goal> get unrankedGoals =>
      _goals.where((g) => !g.isDone && !_priority.contains(g.id)).toList();

  /// Alle offenen Ziele: erst nach Priorität, dann die noch nicht eingeordneten.
  List<Goal> get openGoals => [...rankedGoals, ...unrankedGoals];

  /// Rang (1 = wichtigstes) eines offenen Ziels, oder null.
  int? rankOf(Goal goal) {
    final i = rankedGoals.indexOf(goal);
    return i < 0 ? null : i + 1;
  }

  /// Wichtigkeits-Score eines offenen Ziels (Rang + Dauer seit Eintragen).
  GoalScore scoreOf(Goal goal) => GoalScore.compute(
        rank: rankOf(goal),
        rankedCount: rankedGoals.length,
        createdAt: goal.createdAt,
        now: now,
      );

  /// Offene Ziele nach Score sortiert, höchster zuerst (bei Gleichstand nach Rang).
  List<Goal> get goalsByScore {
    final open = openGoals;
    final scores = {for (final g in open) g.id: scoreOf(g).total};
    final order = {for (final (i, g) in open.indexed) g.id: i};
    return open
      ..sort((a, b) {
        final c = scores[b.id]!.compareTo(scores[a.id]!);
        return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
      });
  }

  DateTime get currentWeekStart => weekStartOf(now);
  WeekResult get currentWeek => evaluateWeek(_goals, currentWeekStart);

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

  GoalCategory? categoryById(String? id) {
    if (id == null) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  GoalCategory? categoryOf(Goal goal) => categoryById(goal.categoryId);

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
      _categories
        ..clear()
        ..addAll(((data['categories'] as List?) ?? [])
            .map((e) => GoalCategory.fromJson(e as Map<String, dynamic>)));
      _priority
        ..clear()
        ..addAll(((data['priority'] as List?) ?? []).cast<String>());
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
        'categories': _categories.map((c) => c.toJson()).toList(),
        'priority': _priority,
      }),
    );
  }

  String _newId() =>
      '${now.microsecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1 << 20).toRadixString(36)}';

  // ---------------------------------------------------------------- Kategorien

  GoalCategory addCategory(String name, int colorValue) {
    final c = GoalCategory(id: _newId(), name: name.trim(), colorValue: colorValue);
    _categories.add(c);
    _save();
    return c;
  }

  void updateCategory(GoalCategory c, {required String name, required int colorValue}) {
    c
      ..name = name.trim()
      ..colorValue = colorValue;
    _save();
  }

  /// Ziele der Kategorie bleiben erhalten und sind danach ohne Kategorie.
  void deleteCategory(GoalCategory c) {
    _categories.remove(c);
    for (final g in _goals) {
      if (g.categoryId == c.id) g.categoryId = null;
    }
    _save();
  }

  void setGoalCategory(Goal goal, String? categoryId) {
    goal.categoryId = categoryId;
    _save();
  }

  // ---------------------------------------------------------------- Ziele

  Goal addGoal(String title,
      {String note = '', String? categoryId, List<String> subtasks = const []}) {
    final goal = Goal(
      id: _newId(),
      title: title.trim(),
      note: note.trim(),
      categoryId: categoryId,
      createdAt: now,
      subtasks: [
        for (final s in subtasks)
          if (s.trim().isNotEmpty) Subtask(id: _newId(), title: s.trim(), createdAt: now),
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
    _priority.remove(goal.id);
    _save();
  }

  void addSubtask(Goal goal, String title) {
    if (title.trim().isEmpty) return;
    goal.subtasks.add(Subtask(id: _newId(), title: title.trim(), createdAt: now));
    _save();
  }

  void renameSubtask(Subtask sub, String title) {
    if (title.trim().isEmpty) return;
    sub.title = title.trim();
    _save();
  }

  void deleteSubtask(Goal goal, Subtask sub) {
    goal.subtasks.remove(sub);
    _save();
  }

  // ---------------------------------------------------------------- Priorität

  /// Übernimmt eine neue Rangliste (z. B. nach einer Swipe-Runde).
  void setPriority(List<String> ranked) {
    _priority
      ..clear()
      ..addAll(ranked);
    _save();
  }

  /// Verschiebt ein Ziel innerhalb der Rangliste der offenen Ziele.
  void moveRanked(int oldIndex, int newIndex) {
    final list = rankedGoals.map((g) => g.id).toList();
    final id = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), id);
    setPriority(list);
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

  /// Ersetzt alle Daten (nur für Demo/Screenshots gedacht).
  void importForDemo(List<Goal> goals, List<GoalCategory> categories, List<String> priority) {
    _goals
      ..clear()
      ..addAll(goals);
    _categories
      ..clear()
      ..addAll(categories);
    setPriority(priority);
  }
}
