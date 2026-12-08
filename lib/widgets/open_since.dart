import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/analytics.dart';
import '../logic/format.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Kompakte Liegezeit eines offenen Ziels, z. B. „◷ 36 T“.
String openSinceText(Goal goal, DateTime now) {
  final days = now.difference(goal.createdAt).inDays;
  return days < 1 ? 'heute' : formatDays(days.toDouble());
}

class OpenSince extends StatelessWidget {
  const OpenSince({super.key, required this.goal, this.prefix = false});

  final Goal goal;

  /// „offen seit 36 T“ statt nur „36 T“.
  final bool prefix;

  @override
  Widget build(BuildContext context) {
    final now = context.watch<AppState>().now;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: context.muted,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    final text = openSinceText(goal, now);
    return Tooltip(
      message: 'Offen seit ${shortDate(goal.createdAt)}${goal.createdAt.year}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.clock, size: 12, color: context.muted),
          const SizedBox(width: 3),
          Text(prefix ? 'offen seit $text' : text, style: style),
        ],
      ),
    );
  }
}
