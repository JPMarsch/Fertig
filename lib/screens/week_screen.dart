import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/completion.dart';
import '../widgets/open_since.dart';
import '../widgets/score_badge.dart';
import '../widgets/week_hero.dart';
import 'goal_detail_screen.dart';

/// Startseite: laufende Woche, nächste Schritte nach Score, Erledigtes.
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
    final next = state.goalsByScore.take(nextCount).toList();
    final unranked = state.unrankedGoals.length;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                Text('Fertig', style: theme.textTheme.headlineMedium),
                const Spacer(),
                Text('KW ${isoWeekNumber(state.currentWeekStart)}',
                    style: theme.textTheme.labelLarge?.copyWith(color: context.muted)),
              ],
            ),
            const SizedBox(height: 28),
            Group(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              children: [WeekHero(result: result, now: state.now, streak: state.streak)],
            ),
            SectionHeader(
              'Als Nächstes',
              trailing: unranked > 0 && state.openGoals.length > 1
                  ? _Link(text: '$unranked einordnen', onTap: onOpenPriorities)
                  : null,
            ),
            if (next.isEmpty)
              _Link(text: 'Ziel anlegen', onTap: onOpenGoals, big: true)
            else
              Group(
                padding: const EdgeInsets.only(left: 8, right: 16),
                children: [for (final goal in next) _NextStepTile(goal: goal)],
              ),
            if (result.completedGoals.isNotEmpty || result.completedSubtasks.isNotEmpty) ...[
              const SectionHeader('Diese Woche'),
              Group(
                padding: const EdgeInsets.only(left: 8, right: 16),
                children: [
                  for (final g in result.completedGoals)
                    _DoneRow(title: g.title, subtitle: 'Ganzes Ziel', strong: true),
                  for (final (g, s) in result.completedSubtasks)
                    _DoneRow(title: s.title, subtitle: g.title),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.text, required this.onTap, this.big = false});

  final String text;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: big ? 12 : 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: (big ? theme.textTheme.titleMedium : theme.textTheme.labelMedium)
                      ?.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 2),
            Icon(CupertinoIcons.chevron_right, size: big ? 16 : 12, color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.title, required this.subtitle, this.strong = false});

  final String title;
  final String subtitle;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Icon(
              strong ? CupertinoIcons.checkmark_seal_fill : CupertinoIcons.checkmark,
              size: 18,
              color: strong ? AppColors.accent : context.muted,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                        color: context.muted, decoration: TextDecoration.lineThrough)),
                Text(subtitle,
                    style: theme.textTheme.labelSmall?.copyWith(color: context.muted)),
              ],
            ),
          ),
        ],
      ),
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
    final sub = goal.subtasks.where((s) => !s.isDone).firstOrNull;

    return InkWell(
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            DoneCheck(
              done: false,
              onTap: () =>
                  sub == null ? toggleGoal(context, goal) : toggleSubtask(context, sub),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sub?.title ?? goal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (state.categoryOf(goal) != null) ...[
                        GoalDot(goalColor(state, goal), size: 6),
                        const SizedBox(width: 6),
                      ],
                      if (sub != null) ...[
                        Flexible(
                          child: Text(goal.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium
                                  ?.copyWith(color: context.muted)),
                        ),
                        const SizedBox(width: 10),
                      ],
                      OpenSince(goal: goal),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ScoreBadge(score: state.scoreOf(goal)),
          ],
        ),
      ),
    );
  }
}
