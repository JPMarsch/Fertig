import 'package:flutter/material.dart';

import '../logic/week_rules.dart';

/// Zeigt den Fortschritt einer Woche: 1 Ziel ODER 3 Unterpunkte.
class WeekProgressCard extends StatelessWidget {
  const WeekProgressCard({super.key, required this.result, this.footer});

  final WeekResult result;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = result.isSuccess;
    final goals = result.completedGoals.length;
    final subs = result.completedSubtasks.length;

    return Card(
      color: success ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: result.progress,
                    strokeWidth: 8,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                  Center(
                    child: success
                        ? Icon(Icons.emoji_events, size: 34, color: scheme.primary)
                        : Text('${(result.progress * 100).round()}%',
                            style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(success ? 'Woche geschafft!' : 'Wochenziel',
                      style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  _Criterion(
                    done: goals >= goalsNeeded,
                    text: 'Ziele fertig: $goals / $goalsNeeded',
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 28),
                    child: Text('oder', style: theme.textTheme.labelSmall),
                  ),
                  _Criterion(
                    done: subs >= subtasksNeeded,
                    text: 'Unterpunkte: $subs / $subtasksNeeded',
                  ),
                  if (footer != null) ...[const SizedBox(height: 8), footer!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Criterion extends StatelessWidget {
  const _Criterion({required this.done, required this.text});

  final bool done;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(done ? Icons.check_circle : Icons.circle_outlined,
            size: 20, color: done ? scheme.primary : scheme.outline),
        const SizedBox(width: 8),
        Text(text),
      ],
    );
  }
}
