import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/week_plan.dart';
import '../state/app_state.dart';
import '../widgets/completion.dart';
import '../widgets/week_progress.dart';
import 'goal_detail_screen.dart';

/// Startseite: laufende Woche, gesperrter Wochenfokus, Erledigtes.
class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, required this.onOpenPlanning});

  final VoidCallback onOpenPlanning;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final result = state.currentWeek;
    final plan = state.planFor(state.currentWeekStart);
    final daysLeft = daysLeftInWeek(state.now);

    return Scaffold(
      appBar: AppBar(title: Text(weekLabel(state.currentWeekStart))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WeekProgressCard(
            result: result,
            footer: Text(
              result.isSuccess
                  ? 'Serie: ${state.streak} ${state.streak == 1 ? 'Woche' : 'Wochen'} 🔥'
                  : 'Noch $daysLeft ${daysLeft == 1 ? 'Tag' : 'Tage'} · Serie: ${state.streak}',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text('Wochenfokus', style: theme.textTheme.titleMedium),
              const SizedBox(width: 6),
              Icon(Icons.lock, size: 16, color: theme.colorScheme.outline),
            ],
          ),
          const SizedBox(height: 4),
          if (plan == null || plan.items.isEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.all_inclusive),
                title: const Text('Kein Fokus festgelegt'),
                subtitle: const Text(
                    'Jeder Abschluss zählt. Einen Fokus kannst du nur für die nächste Woche planen.'),
                trailing: TextButton(
                    onPressed: onOpenPlanning, child: const Text('Planen')),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final item in plan.items) _PlanItemTile(item: item),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Text('Diese Woche fertig', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          if (result.completedGoals.isEmpty && result.completedSubtasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Noch nichts – hak im Tab „Ziele“ einen Unterpunkt ab.'),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final g in result.completedGoals)
                    ListTile(
                      leading: const Icon(Icons.flag),
                      title: Text(g.title),
                      subtitle: Text('Ziel · ${dayAndDate(g.completedAt!)}'),
                    ),
                  for (final (g, s) in result.completedSubtasks)
                    ListTile(
                      leading: const Icon(Icons.check),
                      title: Text(s.title),
                      subtitle: Text('${g.title} · ${dayAndDate(s.completedAt!)}'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanItemTile extends StatelessWidget {
  const _PlanItemTile({required this.item});

  final PlanItem item;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final goal = state.goalById(item.goalId);
    if (goal == null) return const SizedBox.shrink();

    void openGoal() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id)));

    if (item.isWholeGoal) {
      return ListTile(
        leading: DoneCheck(done: goal.isDone, onTap: () => toggleGoal(context, goal)),
        title: Text(goal.title,
            style: goal.isDone
                ? const TextStyle(decoration: TextDecoration.lineThrough)
                : null),
        subtitle: const Text('Ganzes Ziel abschließen'),
        onTap: openGoal,
      );
    }
    final sub = state.subtaskById(goal, item.subtaskId!);
    if (sub == null) return const SizedBox.shrink();
    return ListTile(
      leading: DoneCheck(done: sub.isDone, onTap: () => toggleSubtask(context, sub)),
      title: Text(sub.title,
          style: sub.isDone ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
      subtitle: Text(goal.title),
      onTap: openGoal,
    );
  }
}
