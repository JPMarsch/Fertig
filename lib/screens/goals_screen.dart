import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_widgets.dart';
import '../widgets/common.dart';
import '../widgets/open_since.dart';
import '../widgets/score_badge.dart';
import 'goal_detail_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  static void open(BuildContext context, Goal g) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: g.id)));

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  /// null = alle Kategorien, '' = ohne Kategorie, sonst Kategorie-ID.
  String? _filter;

  bool _matches(Goal g) =>
      _filter == null || (_filter == '' ? g.categoryId == null : g.categoryId == _filter);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    if (_filter != null && _filter != '' && state.categoryById(_filter) == null) {
      _filter = null;
    }
    final open = state.goalsByScore.where(_matches).toList();
    final done = state.doneGoals.where(_matches).toList();
    final anyGoals = state.goals.isNotEmpty;
    final hasUncategorized = state.goals.any((g) => g.categoryId == null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ziele'),
        actions: [
          IconButton(
            tooltip: 'Kategorien',
            icon: const Icon(CupertinoIcons.tag),
            onPressed: () => showCategoryManager(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Neues Ziel',
        onPressed: () => _addGoal(context),
        child: const Icon(CupertinoIcons.add),
      ),
      body: !anyGoals
          ? Center(
              child: EmptyState(
                icon: CupertinoIcons.flag,
                title: 'Noch keine Ziele',
                action: SizedBox(
                  width: 200,
                  child: FilledButton(
                    onPressed: () => _addGoal(context),
                    child: const Text('Erstes Ziel'),
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              children: [
                if (state.categories.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        TextChip(
                          label: 'Alle',
                          selected: _filter == null,
                          onTap: () => setState(() => _filter = null),
                        ),
                        for (final c in state.categories)
                          TextChip(
                            label: c.name,
                            selected: _filter == c.id,
                            onTap: () => setState(() => _filter = c.id),
                          ),
                        if (hasUncategorized)
                          TextChip(
                            label: 'Ohne',
                            selected: _filter == '',
                            onTap: () => setState(() => _filter = ''),
                          ),
                      ],
                    ),
                  ),
                if (open.isEmpty && done.isEmpty)
                  const EmptyState(icon: CupertinoIcons.line_horizontal_3_decrease, title: 'Leer'),
                if (open.isNotEmpty)
                  Group(children: [for (final g in open) _GoalRow(goal: g)]),
                if (done.isNotEmpty) ...[
                  SectionHeader('Fertig',
                      trailing: Text('${done.length}',
                          style: theme.textTheme.labelSmall?.copyWith(color: context.muted))),
                  if (done.isNotEmpty) Group(children: [
                  for (final g in done)
                    InkWell(
                      onTap: () => GoalsScreen.open(context, g),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(g.title,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                      color: context.muted,
                                      decoration: TextDecoration.lineThrough)),
                            ),
                            Text('${shortDate(g.completedAt!)}${g.completedAt!.year}',
                                style: theme.textTheme.labelSmall
                                    ?.copyWith(color: context.muted)),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ],
              ],
            ),
    );
  }

  Future<void> _addGoal(BuildContext context) async {
    final created = await showModalBottomSheet<Goal>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NewGoalSheet(
          initialCategory: _filter == null || _filter == '' ? null : _filter),
    );
    if (created != null && context.mounted) GoalsScreen.open(context, created);
  }
}

/// Schlichter Text-Chip: ausgewählt = gefüllt in Vordergrundfarbe.
class TextChip extends StatelessWidget {
  const TextChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dot,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 6),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? context.ink : context.fill,
            border: Border.all(color: selected ? context.ink : context.line, width: 0.5),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot != null) ...[
                GoalDot(dot!, size: 6),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected ? theme.scaffoldBackgroundColor : context.ink,
                    fontWeight: FontWeight.w500,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final category = state.categoryOf(goal);
    final total = goal.subtasks.length;
    final done = goal.doneSubtaskCount;

    return InkWell(
      onTap: () => GoalsScreen.open(context, goal),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(goal.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (category != null) ...[
                        Flexible(child: CategoryPill(category: category)),
                        const SizedBox(width: 10),
                      ],
                      if (total > 0) ...[
                        Text('$done/$total',
                            style: theme.textTheme.labelMedium?.copyWith(
                                color: context.muted,
                                fontFeatures: const [FontFeature.tabularFigures()])),
                        const SizedBox(width: 10),
                      ],
                      OpenSince(goal: goal),
                    ],
                  ),
                  if (total > 0) ...[
                    const SizedBox(height: 10),
                    ThinBar(value: done / total, height: 2),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 20),
            ScoreBadge(score: state.scoreOf(goal)),
          ],
        ),
      ),
    );
  }
}

class _NewGoalSheet extends StatefulWidget {
  const _NewGoalSheet({this.initialCategory});

  final String? initialCategory;

  @override
  State<_NewGoalSheet> createState() => _NewGoalSheetState();
}

class _NewGoalSheetState extends State<_NewGoalSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  final _subs = TextEditingController();
  late String? _category = widget.initialCategory;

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
          categoryId: _category,
          subtasks: _subs.text.split('\n'),
        );
    Navigator.pop(context, goal);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Neues Ziel', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 20),
          TextField(
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                hintText: 'Ziel'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Warum? (optional)'),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in state.categories)
                TextChip(
                  label: c.name,
                  dot: Color(c.colorValue),
                  selected: _category == c.id,
                  onTap: () =>
                      setState(() => _category = _category == c.id ? null : c.id),
                ),
              TextChip(
                label: '+ Kategorie',
                selected: false,
                onTap: () async {
                  final c = await showCategoryEditor(context);
                  if (c != null) setState(() => _category = c.id);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _subs,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Unterpunkte – einer pro Zeile'),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('Anlegen')),
        ],
      ),
    );
  }
}
