import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../logic/week_rules.dart';
import '../models/week_plan.dart';
import '../state/app_state.dart';

/// Plant den (optionalen) Fokus der NÄCHSTEN Woche.
/// Die laufende Woche kann nicht mehr verplant werden.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final week = state.upcomingWeekStart;
    final items = state.planFor(week)?.items ?? const <PlanItem>[];
    final plannedGoals = items.where((i) => i.isWholeGoal).length;
    final plannedSubs = items.length - plannedGoals;
    final enough = plannedGoals >= goalsNeeded || plannedSubs >= subtasksNeeded;
    final open = state.openGoals;

    void toggle(PlanItem item) => state.togglePlanItem(week, item);

    return Scaffold(
      appBar: AppBar(title: const Text('Nächste Woche planen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(weekLabel(week), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                    'Optional: Wähle, worauf du dich nächste Woche konzentrierst. '
                    'Ab Montag ist der Plan gesperrt – während einer Woche kommen '
                    'keine neuen Wochenziele dazu.',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(enough ? Icons.check_circle : Icons.info_outline,
                          size: 20,
                          color: enough ? theme.colorScheme.primary : theme.colorScheme.outline),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(items.isEmpty
                            ? 'Kein Fokus gewählt – das ist erlaubt.'
                            : '$plannedGoals Ziel(e), $plannedSubs Unterpunkt(e) geplant'
                                '${enough ? ' – reicht für das Wochenziel.' : ' – für das Wochenziel brauchst du 1 Ziel oder 3 Unterpunkte.'}'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (open.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Keine offenen Ziele. Lege zuerst im Tab „Ziele“ eins an.',
                  textAlign: TextAlign.center),
            ),
          for (final goal in open)
            Card(
              child: Column(
                children: [
                  CheckboxListTile(
                    value: state.isPlanned(week, PlanItem(goalId: goal.id)),
                    onChanged: (_) => toggle(PlanItem(goalId: goal.id)),
                    title: Text(goal.title, style: theme.textTheme.titleSmall),
                    subtitle: const Text('Ganzes Ziel abschließen'),
                  ),
                  for (final sub in goal.subtasks.where((s) => !s.isDone))
                    CheckboxListTile(
                      contentPadding: const EdgeInsets.only(left: 40, right: 16),
                      dense: true,
                      value: state.isPlanned(
                          week, PlanItem(goalId: goal.id, subtaskId: sub.id)),
                      onChanged: (_) => toggle(PlanItem(goalId: goal.id, subtaskId: sub.id)),
                      title: Text(sub.title),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
