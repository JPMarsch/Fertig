import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../logic/week_rules.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.amber,
                  value: '${state.streak}',
                  label: 'Serie',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  icon: Icons.calendar_month_rounded,
                  color: theme.colorScheme.primary,
                  value: weeks.isEmpty ? '–' : '$successes/${weeks.length}',
                  label: 'Wochen',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  icon: Icons.emoji_events_rounded,
                  color: const Color(0xFF4C6FD6),
                  value: '${state.doneGoals.length}',
                  label: 'Ziele fertig',
                ),
              ),
            ],
          ),
          if (weeks.isNotEmpty) ...[
            const SectionHeader('Wochen-Kette'),
            _WeekChain(weeks: weeks.reversed.toList(), current: state.currentWeek),
          ],
          const SectionHeader('Vergangene Wochen'),
          if (weeks.isEmpty)
            const EmptyState(
              icon: Icons.insights_rounded,
              title: 'Noch kein Verlauf',
              text: 'Sobald deine erste Woche vorbei ist, siehst du sie hier.',
            ),
          for (final w in weeks) _WeekCard(week: w),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 10),
            Text(value, style: theme.textTheme.headlineSmall),
            Text(label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Eine Reihe von Kästchen – eins pro Woche, grün = geschafft.
class _WeekChain extends StatelessWidget {
  const _WeekChain({required this.weeks, required this.current});

  final List<WeekResult> weeks;
  final WeekResult current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final all = [...weeks, current];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (i, w) in all.indexed)
              Tooltip(
                message: weekLabel(w.weekStart),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: w.isSuccess
                        ? scheme.primary
                        : scheme.outlineVariant.withValues(alpha: 0.4),
                    border: i == all.length - 1
                        ? Border.all(color: scheme.primary, width: 2)
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week});

  final WeekResult week;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ok = week.isSuccess;
    final count = week.completedGoals.length + week.completedSubtasks.length;
    return Card(
      child: ExpansionTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: ok ? scheme.primary.withValues(alpha: 0.12) : scheme.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(ok ? Icons.check_rounded : Icons.close_rounded,
              color: ok ? scheme.primary : scheme.error),
        ),
        title: Text(weekLabel(week.weekStart), style: theme.textTheme.titleSmall),
        subtitle: Text(
          '${week.completedGoals.length} Ziel · ${week.completedSubtasks.length} Unterpunkte',
          style: theme.textTheme.bodySmall,
        ),
        children: [
          if (count == 0)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text('Nichts abgeschlossen.'),
            ),
          for (final g in week.completedGoals)
            ListTile(
              dense: true,
              leading: const Icon(Icons.emoji_events_rounded, color: AppColors.amber),
              title: Text(g.title),
            ),
          for (final (g, s) in week.completedSubtasks)
            ListTile(
              dense: true,
              leading: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: GoalDot(goalColor(state, g)),
              ),
              title: Text(s.title),
              subtitle: Text(g.title),
            ),
        ],
      ),
    );
  }
}
