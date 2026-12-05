import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/completion.dart';
import '../widgets/week_hero.dart';
import 'goal_detail_screen.dart';

/// Startseite: laufende Woche, gesperrter Wochenfokus, Erledigtes.
class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, required this.onOpenPriorities, required this.onOpenGoals});

  /// Wie viele Ziele unter „Als Nächstes“ erscheinen.
  static const nextCount = 4;

  final VoidCallback onOpenPriorities;
  final VoidCallback onOpenGoals;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final result = state.currentWeek;
    final next = state.openGoals.take(nextCount).toList();
    final nothingDone =
        result.completedGoals.isEmpty && result.completedSubtasks.isEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Row(
                children: [
                  Text('Fertig', style: theme.textTheme.headlineMedium),
                  Text('.',
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(color: AppColors.amber)),
                  const Spacer(),
                  Text(weekLabel(state.currentWeekStart).split(' · ').last,
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            WeekHero(result: result, now: state.now, streak: state.streak),
            SectionHeader(
              'Als Nächstes',
              trailing: state.unrankedGoals.isNotEmpty && state.openGoals.length > 1
                  ? TextButton.icon(
                      onPressed: onOpenPriorities,
                      icon: const Icon(Icons.swipe_rounded, size: 18),
                      label: const Text('Priorisieren'),
                    )
                  : null,
            ),
            if (next.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.flag_rounded),
                  title: const Text('Keine offenen Ziele'),
                  subtitle: const Text('Lege ein Langzeitziel an.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenGoals,
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final (i, goal) in next.indexed) ...[
                      if (i > 0) const Divider(height: 1, indent: 60),
                      _NextStepTile(goal: goal),
                    ],
                  ],
                ),
              ),
            if (state.openGoals.length > next.length)
              Align(
                child: TextButton(
                  onPressed: onOpenGoals,
                  child: Text('Alle ${state.openGoals.length} Ziele ansehen'),
                ),
              ),
            const SectionHeader('Diese Woche fertig'),
            if (nothingDone)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bolt_rounded),
                  title: const Text('Noch nichts abgehakt'),
                  subtitle: const Text('Ein kleiner Unterpunkt reicht für den Anfang.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenGoals,
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final g in result.completedGoals)
                      _DoneTile(
                        color: goalColor(state, g),
                        icon: Icons.emoji_events_rounded,
                        title: g.title,
                        subtitle: 'Ganzes Ziel · ${dayAndDate(g.completedAt!)}',
                        highlight: true,
                      ),
                    for (final (g, s) in result.completedSubtasks)
                      _DoneTile(
                        color: goalColor(state, g),
                        icon: Icons.check_rounded,
                        title: s.title,
                        subtitle: '${g.title} · ${dayAndDate(s.completedAt!)}',
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DoneTile extends StatelessWidget {
  const _DoneTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.highlight = false,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: highlight ? AppColors.amber : color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: highlight ? Colors.white : color),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}

/// Ein offenes Ziel mit seinem nächsten offenen Unterpunkt (oder dem Ziel selbst).
class _NextStepTile extends StatelessWidget {
  const _NextStepTile({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final color = goalColor(state, goal);
    final rank = state.rankOf(goal);
    final sub = goal.subtasks.where((s) => !s.isDone).firstOrNull;

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
      leading: DoneCheck(
        done: false,
        color: color,
        onTap: () => sub == null ? toggleGoal(context, goal) : toggleSubtask(context, sub),
      ),
      title: Text(sub?.title ?? 'Ziel abschließen'),
      subtitle: Row(
        children: [
          if (rank != null) ...[
            Text('#$rank',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: color, fontWeight: FontWeight.w800)),
            const SizedBox(width: 6),
          ] else ...[
            GoalDot(color, size: 8),
            const SizedBox(width: 6),
          ],
          Expanded(child: Text(goal.title, overflow: TextOverflow.ellipsis)),
        ],
      ),
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id))),
    );
  }
}
