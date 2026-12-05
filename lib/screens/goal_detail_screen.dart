import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../widgets/completion.dart';

class GoalDetailScreen extends StatelessWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final goal = state.goalById(goalId);
    if (goal == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Ziel gelöscht.')));
    }
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ziel'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => v == 'edit' ? _edit(context, goal) : _delete(context, goal),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Bearbeiten')),
              PopupMenuItem(value: 'delete', child: Text('Löschen')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(goal.title, style: theme.textTheme.headlineSmall),
          if (goal.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(goal.note, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: 8),
          Text(
            goal.isDone
                ? 'Fertig seit ${dayAndDate(goal.completedAt!)}'
                : 'Angelegt am ${shortDate(goal.createdAt)}${goal.createdAt.year}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Text('Unterpunkte', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Card(
            child: Column(
              children: [
                for (final s in goal.subtasks) _SubtaskTile(goal: goal, sub: s),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Unterpunkt hinzufügen'),
                  onTap: () async {
                    final t = await askText(context,
                        title: 'Neuer Unterpunkt', hint: 'z. B. Kapitel 1 schreiben');
                    if (t != null && context.mounted) {
                      context.read<AppState>().addSubtask(goal, t);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          goal.isDone
              ? OutlinedButton.icon(
                  onPressed: () => toggleGoal(context, goal),
                  icon: const Icon(Icons.undo),
                  label: const Text('Wieder öffnen'),
                )
              : FilledButton.icon(
                  onPressed: () => toggleGoal(context, goal),
                  icon: const Icon(Icons.emoji_events),
                  label: const Text('Ganzes Ziel abschließen'),
                ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, Goal goal) async {
    final title = TextEditingController(text: goal.title);
    final note = TextEditingController(text: goal.note);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ziel bearbeiten'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Ziel')),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Warum?')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Speichern')),
        ],
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty && context.mounted) {
      context.read<AppState>().updateGoal(goal, title: title.text, note: note.text);
    }
  }

  Future<void> _delete(BuildContext context, Goal goal) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ziel löschen?'),
        content: const Text(
            'Das Ziel und alle Unterpunkte werden entfernt – auch aus dem Verlauf.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Löschen')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      Navigator.pop(context);
      context.read<AppState>().deleteGoal(goal);
    }
  }
}

class _SubtaskTile extends StatelessWidget {
  const _SubtaskTile({required this.goal, required this.sub});

  final Goal goal;
  final Subtask sub;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: DoneCheck(done: sub.isDone, onTap: () => toggleSubtask(context, sub)),
      title: Text(
        sub.title,
        style: sub.isDone ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
      ),
      subtitle: sub.isDone ? Text('Erledigt ${dayAndDate(sub.completedAt!)}') : null,
      trailing: PopupMenuButton<String>(
        onSelected: (v) async {
          final state = context.read<AppState>();
          if (v == 'delete') {
            state.deleteSubtask(goal, sub);
          } else {
            final t = await askText(context, title: 'Umbenennen', initial: sub.title);
            if (t != null) state.renameSubtask(sub, t);
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'rename', child: Text('Umbenennen')),
          PopupMenuItem(value: 'delete', child: Text('Löschen')),
        ],
      ),
    );
  }
}
