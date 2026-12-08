import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_widgets.dart';
import '../widgets/common.dart';
import '../widgets/completion.dart';
import '../widgets/open_since.dart';
import '../widgets/score_badge.dart';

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
    final category = state.categoryOf(goal);
    final rank = state.rankOf(goal);
    final total = goal.subtasks.length;
    final done = goal.doneSubtaskCount;
    final meta = theme.textTheme.labelMedium?.copyWith(color: context.muted);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(CupertinoIcons.ellipsis),
            onSelected: (v) => switch (v) {
              'edit' => _edit(context, goal),
              'category' => _changeCategory(context, goal),
              _ => _delete(context, goal),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Bearbeiten')),
              PopupMenuItem(value: 'category', child: Text('Kategorie')),
              PopupMenuItem(value: 'delete', child: Text('Löschen')),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (rank != null) Text('#$rank', style: meta),
              GestureDetector(
                onTap: () => _changeCategory(context, goal),
                child: category != null
                    ? CategoryPill(category: category)
                    : Text('+ Kategorie', style: meta),
              ),
              if (goal.isDone)
                Text('Fertig ${shortDate(goal.completedAt!)}', style: meta)
              else
                OpenSince(goal: goal, prefix: true),
            ],
          ),
          const SizedBox(height: 10),
          Text(goal.title, style: theme.textTheme.headlineMedium),
          if (goal.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(goal.note,
                style: theme.textTheme.bodyLarge?.copyWith(color: context.muted)),
          ],
          if (!goal.isDone) ...[
            const SizedBox(height: 32),
            Group(
              padding: const EdgeInsets.all(18),
              children: [ScoreBreakdown(score: state.scoreOf(goal))],
            ),
          ],
          SectionHeader(
            'Unterpunkte',
            trailing: total == 0
                ? null
                : Text('$done/$total', style: meta),
          ),
          if (total > 0) ...[
            ThinBar(value: done / total, height: 4),
            const SizedBox(height: 12),
          ],
          Group(
            padding: const EdgeInsets.only(left: 8, right: 4),
            children: [
          for (final s in goal.subtasks) _SubtaskTile(goal: goal, sub: s),
          InkWell(
            onTap: () async {
              final t = await askText(context, title: 'Neuer Unterpunkt');
              if (t != null && context.mounted) {
                context.read<AppState>().addSubtask(goal, t);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                      width: 44,
                      child: Icon(CupertinoIcons.add, size: 18, color: context.muted)),
                  Text('Hinzufügen',
                      style: theme.textTheme.bodyLarge?.copyWith(color: context.muted)),
                ],
              ),
            ),
          ),
            ],
          ),
          const SizedBox(height: 32),
          goal.isDone
              ? OutlinedButton(
                  onPressed: () => toggleGoal(context, goal),
                  child: const Text('Wieder öffnen'),
                )
              : FilledButton(
                  onPressed: () => toggleGoal(context, goal),
                  child: const Text('Ziel abschließen'),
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
        title: const Text('Ziel löschen?'),
        content: const Text('Auch aus dem Verlauf.'),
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
  const _SubtaskTile({required this.goal, required this.sub});

  final Goal goal;
  final Subtask sub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        DoneCheck(done: sub.isDone, onTap: () => toggleSubtask(context, sub)),
        Expanded(
          child: Text(
            sub.title,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: sub.isDone ? context.muted : null,
              decoration: sub.isDone ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
        PopupMenuButton<String>(
          icon: Icon(CupertinoIcons.ellipsis, size: 18, color: context.muted),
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
      ],
    );
  }
}
