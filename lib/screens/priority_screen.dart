import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/ranking.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_widgets.dart';
import '../widgets/common.dart';
import '../widgets/open_since.dart';
import '../widgets/score_badge.dart';
import '../widgets/swipe_card.dart';
import 'goal_detail_screen.dart';

/// Prioritäten: Rangliste + Swipe-Runden zum Einordnen.
class PriorityScreen extends StatefulWidget {
  const PriorityScreen({super.key});

  @override
  State<PriorityScreen> createState() => _PriorityScreenState();
}

class _PriorityScreenState extends State<PriorityScreen> {
  RankingSession? _session;

  void _start({required bool all}) {
    final state = context.read<AppState>();
    final ranked = all
        ? <String>[]
        : state.rankedGoals.map((g) => g.id).toList();
    final toRank = all
        ? state.openGoals.map((g) => g.id).toList()
        : state.unrankedGoals.map((g) => g.id).toList();
    final session = RankingSession(ranked: ranked, toRank: toRank);
    if (session.isDone) {
      state.setPriority(session.ranked);
      return;
    }
    setState(() => _session = session);
  }

  void _answer(bool higher) {
    final s = _session!;
    s.answer(higher: higher);
    if (s.isDone) {
      context.read<AppState>().setPriority(s.ranked);
      setState(() => _session = null);
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: s == null
          ? _RankingList(key: const ValueKey('list'), onStart: _start)
          : _SwipeView(
              key: const ValueKey('swipe'),
              session: s,
              onAnswer: _answer,
              onCancel: () => setState(() => _session = null),
            ),
    );
  }
}

// ------------------------------------------------------------------ Rangliste

class _RankingList extends StatelessWidget {
  const _RankingList({super.key, required this.onStart});

  final void Function({required bool all}) onStart;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final ranked = state.rankedGoals;
    final unranked = state.unrankedGoals;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prio'),
        actions: [
          if (ranked.length > 1)
            IconButton(
              tooltip: 'Neu sortieren',
              icon: const Icon(CupertinoIcons.arrow_2_circlepath),
              onPressed: () => onStart(all: true),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: ranked.isEmpty && unranked.isEmpty
          ? const Center(
              child: EmptyState(
                icon: CupertinoIcons.arrow_up_arrow_down,
                title: 'Nichts zu sortieren',
              ),
            )
          : CustomScrollView(
              slivers: [
                if (unranked.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: FilledButton(
                        onPressed: () => onStart(all: false),
                        child: Text(
                          unranked.length == 1
                              ? '1 neues Ziel einordnen'
                              : '${unranked.length} neue Ziele einordnen',
                        ),
                      ),
                    ),
                  ),
                if (ranked.isNotEmpty) ...[
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader('Rang', trailing: _ScoreLabel()),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    sliver: DecoratedSliver(
                      decoration: BoxDecoration(
                        color: context.fill,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      sliver: SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverReorderableList(
                          itemCount: ranked.length,
                          onReorderItem: state.moveRanked,
                          proxyDecorator: (child, _, _) => Material(
                            color: context.fill,
                            borderRadius: BorderRadius.circular(16),
                            child: child,
                          ),
                          itemBuilder: (ctx, i) =>
                              ReorderableDelayedDragStartListener(
                                key: ValueKey(ranked[i].id),
                                index: i,
                                child: _RankTile(
                                  goal: ranked[i],
                                  rank: i + 1,
                                  last: i == ranked.length - 1,
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ScoreLabel extends StatelessWidget {
  const _ScoreLabel();

  @override
  Widget build(BuildContext context) => Text(
    'SCORE',
    style: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.muted,
      letterSpacing: 1.4,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _RankTile extends StatelessWidget {
  const _RankTile({required this.goal, required this.rank, required this.last});

  final Goal goal;
  final int rank;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final category = state.categoryOf(goal);

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id)),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: context.line)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Text(
                '$rank',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: rank == 1 ? AppColors.accent : context.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(goal.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (category != null) ...[
                        Flexible(child: CategoryPill(category: category)),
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
            const SizedBox(width: 8),
            Icon(
              CupertinoIcons.line_horizontal_3,
              size: 18,
              color: context.muted,
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Swipen

class _SwipeView extends StatelessWidget {
  const _SwipeView({
    super.key,
    required this.session,
    required this.onAnswer,
    required this.onCancel,
  });

  final RankingSession session;
  final void Function(bool higher) onAnswer;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final s = session;
    final current = state.goalById(s.current!)!;
    final opponent = state.goalById(s.opponent!)!;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.xmark),
          tooltip: 'Abbrechen',
          onPressed: onCancel,
        ),
        title: Text(
          '${s.placed + 1} / ${s.total}',
          style: theme.textTheme.labelLarge?.copyWith(color: context.muted),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ThinBar(value: s.placed / s.total, height: 3),
              const SizedBox(height: 20),
              Group(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WICHTIGER ALS',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: context.muted,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          opponent.title,
                          key: ValueKey(opponent.id),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Angedeuteter Stapel hinter der Karte.
                    Positioned.fill(
                      top: 18,
                      bottom: -10,
                      left: 18,
                      right: 18,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.fill,
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      bottom: 8,
                      child: SwipeCard(
                        onSwiped: onAnswer,
                        child: _GoalSwipeFace(goal: current),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _HintPill(left: true),
                  SizedBox(width: 10),
                  _HintPill(left: false),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zeigt die Wischrichtungen an (keine Buttons).
class _HintPill extends StatelessWidget {
  const _HintPill({required this.left});

  final bool left;

  @override
  Widget build(BuildContext context) {
    final color = left ? context.muted : AppColors.accent;
    final style = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(color: color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: left ? context.fill : AppColors.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: left
            ? [
                Icon(CupertinoIcons.arrow_left, size: 14, color: color),
                const SizedBox(width: 6),
                Text('Nein', style: style),
              ]
            : [
                Text('Ja', style: style),
                const SizedBox(width: 6),
                Icon(CupertinoIcons.arrow_right, size: 14, color: color),
              ],
      ),
    );
  }
}

class _GoalSwipeFace extends StatelessWidget {
  const _GoalSwipeFace({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final category = state.categoryOf(goal);
    final total = goal.subtasks.length;
    // Karte invertiert: schwarz im hellen, weiß im dunklen Modus.
    final bg = context.ink;
    final fg = theme.scaffoldBackgroundColor;

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (category != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GoalDot(Color(category.colorValue), size: 6),
                const SizedBox(width: 6),
                Text(
                  category.name,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          const Spacer(),
          Text(
            goal.title,
            style: theme.textTheme.displaySmall?.copyWith(
              color: fg,
              height: 1.05,
            ),
          ),
          if (total > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${goal.doneSubtaskCount}/$total',
              style: theme.textTheme.labelLarge?.copyWith(
                color: fg.withValues(alpha: 0.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
