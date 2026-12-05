import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_widgets.dart';
import '../widgets/common.dart';
import '../widgets/progress_ring.dart';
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
    if (_filter != null && _filter != '' && state.categoryById(_filter) == null) {
      _filter = null;
    }
    final open = state.openGoals.where(_matches).toList();
    final done = state.doneGoals.where(_matches).toList();
    final anyGoals = state.goals.isNotEmpty;
    final hasUncategorized = state.goals.any((g) => g.categoryId == null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ziele'),
        actions: [
          IconButton(
            tooltip: 'Kategorien',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => showCategoryManager(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addGoal(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Neues Ziel'),
      ),
      body: !anyGoals
          ? Center(
              child: EmptyState(
                icon: Icons.flag_rounded,
                title: 'Was willst du fertig machen?',
                text: 'Lege dein erstes Langzeitziel an und zerlege es in kleine Unterpunkte.',
                action: FilledButton.icon(
                  onPressed: () => _addGoal(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Erstes Ziel anlegen'),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
              children: [
                if (state.categories.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'Alle',
                          selected: _filter == null,
                          onTap: () => setState(() => _filter = null),
                        ),
                        for (final c in state.categories)
                          _FilterChip(
                            label: c.name,
                            color: Color(c.colorValue),
                            selected: _filter == c.id,
                            onTap: () => setState(() => _filter = c.id),
                          ),
                        if (hasUncategorized)
                          _FilterChip(
                            label: 'Ohne',
                            selected: _filter == '',
                            onTap: () => setState(() => _filter = ''),
                          ),
                      ],
                    ),
                  ),
                if (open.isEmpty && done.isEmpty)
                  const EmptyState(
                    icon: Icons.filter_alt_off_rounded,
                    title: 'Keine Ziele hier',
                    text: 'In dieser Kategorie gibt es noch keine Ziele.',
                  ),
                for (final g in open) _GoalCard(goal: g),
                if (done.isNotEmpty) ...[
                  SectionHeader('Fertig', icon: Icons.emoji_events_rounded,
                      trailing: Text('${done.length}')),
                  Card(
                    child: Column(
                      children: [
                        for (final g in done)
                          ListTile(
                            leading: const Icon(Icons.emoji_events_rounded,
                                color: AppColors.amber),
                            title: Text(g.title),
                            subtitle: Text(
                                'Abgeschlossen am ${shortDate(g.completedAt!)}${g.completedAt!.year}'),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => GoalsScreen.open(context, g),
                          ),
                      ],
                    ),
                  ),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        avatar: color == null ? null : CircleAvatar(backgroundColor: c, radius: 5),
        selectedColor: c.withValues(alpha: 0.18),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: selected ? c : scheme.onSurface,
        ),
        shape: StadiumBorder(
            side: BorderSide(color: selected ? c : scheme.outlineVariant)),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final color = goalColor(state, goal);
    final rank = state.rankOf(goal);
    final category = state.categoryOf(goal);
    final total = goal.subtasks.length;
    final done = goal.doneSubtaskCount;
    final next = goal.subtasks.where((s) => !s.isDone).firstOrNull;

    return Card(
      child: InkWell(
        onTap: () => GoalsScreen.open(context, goal),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (rank != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: color,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('#$rank',
                                        style: theme.textTheme.labelSmall?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (category != null) CategoryPill(category: category),
                              ],
                            ),
                            if (rank != null || category != null) const SizedBox(height: 8),
                            Text(goal.title, style: theme.textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                              total == 0
                                  ? 'Noch keine Unterpunkte'
                                  : '$done von $total Unterpunkten',
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                            ),
                            if (next != null) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(Icons.arrow_forward_rounded, size: 15, color: color),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text('Als Nächstes: ${next.title}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(color: color)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ProgressRing(
                        value: total == 0 ? 0 : done / total,
                        size: 52,
                        stroke: 6,
                        colors: [color],
                        track: color.withValues(alpha: 0.12),
                        child: Text(
                          total == 0 ? '–' : '${(done * 100 / total).round()}%',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
          Text('Neues Langzeitziel', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 20),
          TextField(
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                labelText: 'Ziel', hintText: 'z. B. Marathon laufen'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Warum? (optional)'),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in state.categories)
                _FilterChip(
                  label: c.name,
                  color: Color(c.colorValue),
                  selected: _category == c.id,
                  onTap: () =>
                      setState(() => _category = _category == c.id ? null : c.id),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Kategorie'),
                shape: const StadiumBorder(),
                onPressed: () async {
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
            decoration: const InputDecoration(
              labelText: 'Unterpunkte (einer pro Zeile)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('Ziel anlegen')),
        ],
      ),
    );
  }
}
