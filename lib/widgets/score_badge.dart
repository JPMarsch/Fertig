import 'package:flutter/material.dart';

import '../logic/scoring.dart';
import '../theme.dart';
import 'common.dart';

/// Farbe einer Score-Zahl: nur „brennende“ Ziele bekommen den Akzent.
Color scoreColor(BuildContext context, GoalScore score) => switch (score.level) {
      ScoreLevel.hot => AppColors.accent,
      ScoreLevel.high => context.ink,
      _ => context.muted,
    };

/// Der Score als schlichte Zahl.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.score});

  final GoalScore score;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Wichtigkeit: ${score.rankPart.round()} Rang + ${score.agePart.round()} Dauer',
      child: Text(
        '${score.total}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: scoreColor(context, score),
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}

/// Aufschlüsselung des Scores für die Detailansicht.
class ScoreBreakdown extends StatelessWidget {
  const ScoreBreakdown({super.key, required this.score});

  final GoalScore score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.labelMedium?.copyWith(color: context.muted);

    Widget part(String label, double value, double max) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(label, style: small),
                  const Spacer(),
                  Text('${value.round()}/${max.round()}', style: small),
                ],
              ),
              const SizedBox(height: 8),
              ThinBar(value: value / max, color: scoreColor(context, score)),
            ],
          ),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${score.total}',
          style: theme.textTheme.displaySmall?.copyWith(
            color: scoreColor(context, score),
            height: 1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 20),
        part('Rang', score.rankPart, GoalScore.rankPoints),
        const SizedBox(width: 16),
        part('Dauer', score.agePart, GoalScore.agePoints),
      ],
    );
  }
}
