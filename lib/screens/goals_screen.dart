import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import 'goal_detail_screen.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final open = state.openGoals;
    final done = state.doneGoals;

    return Scaffold(
      appBar: AppBar(title: const Text('Langzeitziele')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addGoal(context),
        icon: const Icon(Icons.add),
        label: const Text('Ziel'),
      ),
      body: open.isEmpty && done.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Lege dein erstes Langzeitziel an und zerlege es in Unterpunkte.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                for (final g in open) _GoalCard(goal: g),
                if (done.isNotEmpty)
                  ExpansionTile(
                    title: Text('Fertig (${done.length})'),
                    children: [
                      for (final g in done)
                        ListTile(
                          leading: const Icon(Icons.emoji_events),
                          title: Text(g.title),
                          subtitle: Text('Abgeschlossen ${shortDate(g.completedAt!)}${g.completedAt!.year}'),
                          onTap: () => _open(context, g),
                        ),
                    ],
                  ),
              ],
            ),
    );
  }

  static void _open(BuildContext context, Goal g) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: g.id)));

  Future<void> _addGoal(BuildContext context) async {
    final created = await showModalBottomSheet<Goal>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _NewGoalSheet(),
    );
    if (created != null && context.mounted) _open(context, created);
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final total = goal.subtasks.length;
    final done = goal.doneSubtaskCount;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        title: Text(goal.title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: total == 0
              ? const Text('Noch keine Unterpunkte')
              : Row(
                  children: [
                    Expanded(child: LinearProgressIndicator(value: done / total)),
                    const SizedBox(width: 12),
                    Text('$done/$total'),
                  ],
                ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => GoalsScreen._open(context, goal),
      ),
    );
  }
}

class _NewGoalSheet extends StatefulWidget {
  const _NewGoalSheet();

  @override
  State<_NewGoalSheet> createState() => _NewGoalSheetState();
}

class _NewGoalSheetState extends State<_NewGoalSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  final _subs = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _subs.dispose();
    super.dispose();
  }

  void _save() {
    if (_title.text.trim().isEmpty) return;
    final goal = context.read<AppState>().addGoal(
          _title.text,
          note: _note.text,
          subtasks: _subs.text.split('\n'),
        );
    Navigator.pop(context, goal);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Neues Langzeitziel', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Ziel', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                labelText: 'Warum? (optional)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subs,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Unterpunkte (einer pro Zeile, optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Anlegen')),
        ],
      ),
    );
  }
}
