import 'package:flutter/material.dart';

import '../logic/week_rules.dart';
import '../theme.dart';
import 'common.dart';

/// Kopfbereich der Startseite: große Prozentzahl, dünner Balken, Kriterien, Tage.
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
    final small = theme.textTheme.labelMedium?.copyWith(color: context.muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: result.progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text(
                '${(v * 100).round()}',
                style: theme.textTheme.displayLarge?.copyWith(
                  height: 0.9,
                  fontSize: 88,
                  color: success ? AppColors.accent : context.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text('%',
                  style: theme.textTheme.headlineSmall?.copyWith(color: context.muted)),
            ),
            const Spacer(),
            if (streak > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text('$streak× in Folge', style: small),
              ),
          ],
        ),
        const SizedBox(height: 16),
        ThinBar(value: result.progress, height: 6, color: success ? AppColors.accent : null),
        const SizedBox(height: 14),
        Row(
          children: [
            _Criterion(label: 'Ziel', value: '$goals/$goalsNeeded', done: goals >= goalsNeeded),
            const SizedBox(width: 20),
            _Criterion(
                label: 'Punkte', value: '$subs/$subtasksNeeded', done: subs >= subtasksNeeded),
            const Spacer(),
            _DayStrip(result: result, now: now),
          ],
        ),
      ],
    );
  }
}

class _Criterion extends StatelessWidget {
  const _Criterion({required this.label, required this.value, required this.done});

  final String label;
  final String value;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: '$label ', style: style?.copyWith(color: context.muted)),
        TextSpan(
          text: value,
          style: style?.copyWith(
            color: done ? AppColors.accent : context.ink,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ]),
    );
  }
}

/// Mo–So als sieben Punkte: gefüllt = an dem Tag etwas abgeschlossen, Ring = heute.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.result, required this.now});

  final WeekResult result;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final activeDays = <int>{
      for (final g in result.completedGoals) g.completedAt!.weekday,
      for (final (_, s) in result.completedSubtasks) s.completedAt!.weekday,
    };
    return Row(
      children: [
        for (var d = 1; d <= 7; d++)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(left: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: activeDays.contains(d)
                  ? context.ink
                  : d == now.weekday
                      ? Colors.transparent
                      : context.line,
              border: d == now.weekday ? Border.all(color: context.ink, width: 1.5) : null,
            ),
          ),
      ],
    );
  }
}
