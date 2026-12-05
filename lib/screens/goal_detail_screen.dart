import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_widgets.dart';
import '../widgets/common.dart';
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
    final color = goalColor(state, goal);
    final category = state.categoryOf(goal);
    final rank = state.rankOf(goal);
    final total = goal.subtasks.length;
    final done = goal.doneSubtaskCount;

    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (v) => switch (v) {
              'edit' => _edit(context, goal),
              'category' => _changeCategory(context, goal),
              _ => _delete(context, goal),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Bearbeiten')),
              PopupMenuItem(value: 'category', child: Text('Kategorie ändern')),
              PopupMenuItem(value: 'delete', child: Text('Löschen')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          // Kopfkarte in der Farbe des Ziels
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, Color.lerp(color, Colors.black, 0.35)!],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (rank != null) _HeaderPill(text: 'Prio #$rank'),
                    GestureDetector(
                      onTap: () => _changeCategory(context, goal),
                      child: category != null
                          ? CategoryPill(category: category, onDark: true)
                          : const _HeaderPill(text: '+ Kategorie'),
                    ),
                    _HeaderPill(
                      text: goal.isDone
                          ? 'Fertig seit ${dayAndDate(goal.completedAt!)}'
                          : 'Seit ${shortDate(goal.createdAt)}${goal.createdAt.year}',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(goal.title,
                    style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
                if (goal.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(goal.note,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                ],
                if (total > 0) ...[
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: done / total),
                      duration: const Duration(milliseconds: 500),
                      builder: (_, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 8,
                        color: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('$done von $total Unterpunkten erledigt',
                      style: theme.textTheme.labelMedium?.copyWith(color: Colors.white)),
                ],
              ],
            ),
          ),
          const SectionHeader('Unterpunkte'),
          Card(
            child: Column(
              children: [
                for (final s in goal.subtasks) ...[
                  _SubtaskTile(goal: goal, sub: s, color: color),
                  const Divider(height: 1, indent: 60),
                ],
                ListTile(
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(Icons.add_rounded, color: color),
                  ),
                  title: Text('Unterpunkt hinzufügen', style: TextStyle(color: color)),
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
                  icon: const Icon(Icons.undo_rounded),
                  label: const Text('Wieder öffnen'),
                )
              : FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: color),
                  onPressed: () => toggleGoal(context, goal),
                  icon: const Icon(Icons.emoji_events_rounded),
                  label: const Text('Ganzes Ziel abschließen'),
                ),
        ],
      ),
    );
  }

  Future<void> _changeCategory(BuildContext context, Goal goal) async {
    final picked = await pickCategory(context, current: goal.categoryId);
    if (picked != null && context.mounted) {
      context.read<AppState>().setGoalCategory(goal, picked.id);
    }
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
            const SizedBox(height: 12),
            TextField(controller: note, decoration: const InputDecoration(labelText: 'Warum?')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Speichern')),
        ],
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty && context.mounted) {
      context.read<AppState>().updateGoal(goal, title: title.text, note: note.text);
    }
    title.dispose();
    note.dispose();
  }

  Future<void> _delete(BuildContext context, Goal goal) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Ziel löschen?'),
        content: const Text(
            'Das Ziel und alle Unterpunkte werden entfernt – auch aus dem Verlauf.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Löschen')),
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
  const _SubtaskTile({required this.goal, required this.sub, required this.color});

  final Goal goal;
  final Subtask sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(8, 2, 4, 2),
      leading: DoneCheck(
          done: sub.isDone, color: color, onTap: () => toggleSubtask(context, sub)),
      title: Text(
        sub.title,
        style: sub.isDone
            ? TextStyle(
                decoration: TextDecoration.lineThrough, color: theme.colorScheme.outline)
            : null,
      ),
      subtitle: sub.isDone ? Text('Erledigt ${dayAndDate(sub.completedAt!)}') : null,
      trailing: PopupMenuButton<String>(
        icon: Icon(Icons.more_vert_rounded, color: theme.colorScheme.outline),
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

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}
