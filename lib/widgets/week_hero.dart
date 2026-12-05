import 'package:flutter/material.dart';

import '../logic/format.dart';
import '../logic/week_rules.dart';
import '../theme.dart';
import 'progress_ring.dart';

/// Großer Kopfbereich der Startseite: Ring, Kriterien, Tagesstreifen, Serie.
class WeekHero extends StatelessWidget {
  const WeekHero({
    super.key,
    required this.result,
    required this.now,
    required this.streak,
  });

  final WeekResult result;
  final DateTime now;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final success = result.isSuccess;
    final goals = result.completedGoals.length;
    final subs = result.completedSubtasks.length;
    final daysLeft = daysLeftInWeek(now);
    const onHero = Colors.white;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.forest, AppColors.forestDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.forestDeep.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KW ${isoWeekNumber(result.weekStart)}',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: AppColors.mint, letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      success ? 'Woche\ngeschafft!' : 'Diese\nWoche',
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(color: onHero, height: 1.05),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      success
                          ? 'Alles weitere ist Bonus.'
                          : 'Noch $daysLeft ${daysLeft == 1 ? 'Tag' : 'Tage'}',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: onHero.withValues(alpha: 0.75)),
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: result.progress,
                size: 118,
                stroke: 12,
                colors: success
                    ? const [AppColors.amber, Color(0xFFFFD98A), AppColors.amber]
                    : const [AppColors.mint, Color(0xFFB8F0D6)],
                track: Colors.white.withValues(alpha: 0.12),
                child: success
                    ? const Icon(Icons.emoji_events_rounded,
                        size: 48, color: AppColors.amber)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${(result.progress * 100).round()}%',
                              style: theme.textTheme.headlineSmall
                                  ?.copyWith(color: onHero)),
                        ],
                      ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _CriterionPill(
                  icon: Icons.flag_rounded,
                  label: 'Ziel',
                  value: '$goals/$goalsNeeded',
                  done: goals >= goalsNeeded,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('oder',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: onHero.withValues(alpha: 0.6))),
              ),
              Expanded(
                child: _CriterionPill(
                  icon: Icons.checklist_rounded,
                  label: 'Punkte',
                  value: '$subs/$subtasksNeeded',
                  done: subs >= subtasksNeeded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _DayStrip(result: result, now: now),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  size: 18, color: AppColors.amber),
              const SizedBox(width: 6),
              Text(
                streak == 0
                    ? 'Starte deine Serie'
                    : '$streak ${streak == 1 ? 'Woche' : 'Wochen'} in Folge',
                style: theme.textTheme.labelLarge?.copyWith(color: onHero),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CriterionPill extends StatelessWidget {
  const _CriterionPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.done,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = done ? AppColors.forestDeep : Colors.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: done ? AppColors.mint : Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(done ? Icons.check_circle_rounded : icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(color: fg)),
          ),
          Text(value, style: theme.textTheme.titleSmall?.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Mo–So: heute hervorgehoben, Tage mit Abschlüssen gefüllt.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.result, required this.now});

  final WeekResult result;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeDays = <int>{
      for (final g in result.completedGoals) g.completedAt!.weekday,
      for (final (_, s) in result.completedSubtasks) s.completedAt!.weekday,
    };
    const names = ['M', 'D', 'M', 'D', 'F', 'S', 'S'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var d = 1; d <= 7; d++)
          Builder(builder: (_) {
            final isToday = d == now.weekday;
            final active = activeDays.contains(d);
            final past = d < now.weekday;
            return Column(
              children: [
                Text(names[d - 1],
                    style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: isToday ? 1 : 0.55))),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? AppColors.mint
                        : Colors.white.withValues(alpha: past ? 0.06 : 0.1),
                    border: isToday
                        ? Border.all(color: Colors.white, width: 2)
                        : null,
                  ),
                  child: active
                      ? const Icon(Icons.check_rounded,
                          size: 16, color: AppColors.forestDeep)
                      : null,
                ),
              ],
            );
          }),
      ],
    );
  }
}
