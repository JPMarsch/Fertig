import 'logic/week_rules.dart';
import 'models/goal.dart';
import 'models/category.dart';
import 'state/app_state.dart';

/// Beispieldaten für Screenshots: `flutter run --dart-define=DEMO=true`.
void seedDemo(AppState state) {
  final now = state.now;
  final week = weekStartOf(now);
  DateTime ago(int weeks, int day) =>
      DateTime(week.year, week.month, week.day - 7 * weeks + day, 18);
  final today = DateTime(now.year, now.month, now.day, 9);

  final creative = GoalCategory(id: 'c-creative', name: 'Kreativ', colorValue: 0xFF9B5DE5);
  final health = GoalCategory(id: 'c-health', name: 'Gesundheit', colorValue: 0xFF2E8B6E);
  final learn = GoalCategory(id: 'c-learn', name: 'Lernen', colorValue: 0xFF4C6FD6);
  final home = GoalCategory(id: 'c-home', name: 'Zuhause', colorValue: 0xFFE07A4F);

  final book = Goal(
    categoryId: creative.id,
    id: 'demo-book',
    title: 'Roman schreiben',
    note: 'Die Geschichte, die ich seit Jahren im Kopf habe.',
    createdAt: ago(5, 0),
    subtasks: [
      Subtask(id: 'b1', title: 'Plot skizzieren', completedAt: ago(4, 1)),
      Subtask(id: 'b2', title: 'Figuren ausarbeiten', completedAt: ago(4, 3)),
      Subtask(id: 'b3', title: 'Kapitel 1 schreiben', completedAt: ago(4, 5)),
      Subtask(id: 'b4', title: 'Kapitel 2 schreiben', completedAt: ago(2, 2)),
      Subtask(id: 'b5', title: 'Kapitel 3 schreiben', completedAt: ago(0, 0)),
      Subtask(id: 'b6', title: 'Kapitel 4 schreiben'),
      Subtask(id: 'b7', title: 'Überarbeitung'),
    ],
  );
  final run = Goal(
    categoryId: health.id,
    id: 'demo-run',
    title: 'Halbmarathon laufen',
    createdAt: ago(5, 1),
    subtasks: [
      Subtask(id: 'r1', title: 'Laufschuhe kaufen', completedAt: ago(3, 0)),
      Subtask(id: 'r2', title: '5 km am Stück', completedAt: ago(3, 2)),
      Subtask(id: 'r3', title: '10 km am Stück', completedAt: ago(3, 6)),
      Subtask(id: 'r4', title: 'Für einen Lauf anmelden', completedAt: today),
      Subtask(id: 'r5', title: '15 km am Stück'),
    ],
  );
  final spanish = Goal(
    categoryId: learn.id,
    id: 'demo-es',
    title: 'Spanisch B1',
    createdAt: ago(5, 2),
    subtasks: [
      Subtask(id: 'e1', title: 'A2-Kurs abschließen'),
      Subtask(id: 'e2', title: 'Tandempartner finden'),
    ],
  );
  final guitar = Goal(
    id: 'demo-guitar',
    categoryId: creative.id,
    title: 'Gitarre lernen',
    note: 'Am Lagerfeuer drei Songs spielen können.',
    createdAt: ago(0, 1),
    subtasks: [
      Subtask(id: 'g1', title: 'Gitarre besorgen'),
      Subtask(id: 'g2', title: 'Erste 4 Akkorde'),
    ],
  );
  final desk = Goal(
    categoryId: home.id,
    id: 'demo-desk',
    title: 'Arbeitszimmer einrichten',
    createdAt: ago(5, 0),
    completedAt: ago(1, 4),
  );

  state.importForDemo(
    [book, run, spanish, desk, guitar],
    [creative, health, learn, home],
    // Gitarre ist noch nicht eingeordnet -> erscheint im Prio-Tab zum Swipen.
    ['demo-run', 'demo-book', 'demo-es'],
  );
}
