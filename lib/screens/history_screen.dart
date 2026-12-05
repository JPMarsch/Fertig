import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../state/app_state.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final weeks = state.pastWeeks;
    final successes = weeks.where((w) => w.isSuccess).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Verlauf')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _Stat(label: 'Aktuelle Serie', value: '${state.streak}')),
              Expanded(
                  child: _Stat(
                      label: 'Geschaffte Wochen',
                      value: weeks.isEmpty ? '–' : '$successes/${weeks.length}')),
              Expanded(child: _Stat(label: 'Ziele fertig', value: '${state.doneGoals.length}')),
            ],
          ),
          const SizedBox(height: 16),
          if (weeks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Hier erscheinen deine abgeschlossenen Wochen.',
                  textAlign: TextAlign.center),
            ),
          for (final w in weeks)
            Card(
              child: ExpansionTile(
                leading: Icon(
                  w.isSuccess ? Icons.check_circle : Icons.cancel_outlined,
                  color: w.isSuccess ? theme.colorScheme.primary : theme.colorScheme.error,
                ),
                title: Text(weekLabel(w.weekStart)),
                subtitle: Text(
                    '${w.completedGoals.length} Ziel(e) · ${w.completedSubtasks.length} Unterpunkt(e)'),
                children: [
                  for (final g in w.completedGoals)
                    ListTile(dense: true, leading: const Icon(Icons.flag), title: Text(g.title)),
                  for (final (g, s) in w.completedSubtasks)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.check),
                      title: Text(s.title),
                      subtitle: Text(g.title),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value, style: theme.textTheme.headlineMedium),
        Text(label, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}
