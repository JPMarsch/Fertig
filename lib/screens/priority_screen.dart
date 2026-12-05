import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/ranking.dart';
import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/category_widgets.dart';
import '../widgets/common.dart';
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
    final ranked = all ? <String>[] : state.rankedGoals.map((g) => g.id).toList();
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
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rangliste aktualisiert.')));
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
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
    final theme = Theme.of(context);
    final ranked = state.rankedGoals;
    final unranked = state.unrankedGoals;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prioritäten'),
        actions: [
          if (ranked.length > 1)
            IconButton(
              tooltip: 'Alles neu sortieren',
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: () => onStart(all: true),
            ),
        ],
      ),
      body: ranked.isEmpty && unranked.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.swipe_rounded,
                title: 'Noch nichts zu sortieren',
                text: 'Lege im Tab „Ziele“ ein paar Langzeitziele an – dann ordnest du sie hier per Swipe.',
              ),
            )
          : CustomScrollView(
              slivers: [
                if (unranked.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    sliver: SliverToBoxAdapter(
                      child: _SwipeBanner(
                        count: unranked.length,
                        onTap: () => onStart(all: false),
                      ),
                    ),
                  ),
                if (ranked.isNotEmpty) ...[
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader('Rangliste'),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverReorderableList(
                      itemCount: ranked.length,
                      onReorderItem: state.moveRanked,
                      itemBuilder: (ctx, i) => ReorderableDelayedDragStartListener(
                        key: ValueKey(ranked[i].id),
                        index: i,
                        child: _RankTile(goal: ranked[i], rank: i + 1),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                      child: Text(
                        'Lange drücken und ziehen zum Feinjustieren.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _SwipeBanner extends StatelessWidget {
  const _SwipeBanner({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [AppColors.forest, AppColors.forestDeep],
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.swipe_rounded, color: AppColors.mint, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count == 1 ? '1 Ziel ohne Prio' : '$count Ziele ohne Prio',
                        style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text('Jetzt einordnen – per Swipe',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: Colors.white.withValues(alpha: 0.75))),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RankTile extends StatelessWidget {
  const _RankTile({required this.goal, required this.rank});

  final Goal goal;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final color = goalColor(state, goal);
    final category = state.categoryOf(goal);
    final top = rank <= 3;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
        leading: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: top ? color : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$rank',
              style: theme.textTheme.titleMedium?.copyWith(
                  color: top ? Colors.white : color, fontWeight: FontWeight.w800)),
        ),
        title: Text(goal.title, style: theme.textTheme.titleMedium),
        subtitle: category == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: CategoryPill(category: category)),
              ),
        trailing: Icon(Icons.drag_indicator_rounded, color: theme.colorScheme.outline),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => GoalDetailScreen(goalId: goal.id))),
      ),
    );
  }
}

// ------------------------------------------------------------------ Swipen

class _SwipeView extends StatefulWidget {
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
  State<_SwipeView> createState() => _SwipeViewState();
}

class _SwipeViewState extends State<_SwipeView> {
  final _card = GlobalKey<SwipeCardState>();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final s = widget.session;
    final current = state.goalById(s.current!)!;
    final opponent = state.goalById(s.opponent!)!;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Abbrechen',
          onPressed: widget.onCancel,
        ),
        title: Text('Ziel ${s.placed + 1} von ${s.total}',
            style: theme.textTheme.titleMedium),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: s.placed / s.total,
            backgroundColor: Colors.transparent,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            children: [
              // Vergleichsziel
              Text('Ist dieses Ziel wichtiger als …',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 10),
              _OpponentCard(goal: opponent),
              const SizedBox(height: 18),
              Expanded(
                child: SwipeCard(
                  key: _card,
                  onSwiped: widget.onAnswer,
                  child: _GoalSwipeFace(goal: current),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RoundButton(
                    icon: Icons.arrow_downward_rounded,
                    label: 'Niedriger',
                    color: const Color(0xFFE0574F),
                    onTap: () => _card.currentState?.swipe(false),
                  ),
                  _RoundButton(
                    icon: Icons.arrow_upward_rounded,
                    label: 'Höher',
                    color: const Color(0xFF2E9E6E),
                    onTap: () => _card.currentState?.swipe(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpponentCard extends StatelessWidget {
  const _OpponentCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final color = goalColor(state, goal);
    final rank = state.rankOf(goal);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(goal.id),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
        ),
        child: Row(
          children: [
            GoalDot(color, size: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Text(goal.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium),
            ),
            if (rank != null)
              Text('#$rank',
                  style: theme.textTheme.labelLarge?.copyWith(color: color)),
          ],
        ),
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
    final color = goalColor(state, goal);
    final category = state.categoryOf(goal);
    final total = goal.subtasks.length;

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.4)!],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (category != null) CategoryPill(category: category, onDark: true),
          const Spacer(),
          Text(goal.title,
              style: theme.textTheme.displaySmall
                  ?.copyWith(color: Colors.white, fontSize: 34, height: 1.1)),
          if (goal.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(goal.note,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
          ],
          const SizedBox(height: 18),
          Text(
            total == 0
                ? 'Keine Unterpunkte'
                : '${goal.doneSubtaskCount} von $total Unterpunkten erledigt',
            style: theme.textTheme.labelLarge
                ?.copyWith(color: Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.arrow_back_rounded,
                  color: Colors.white.withValues(alpha: 0.6), size: 18),
              const SizedBox(width: 6),
              Text('niedriger',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.6))),
              const Spacer(),
              Text('höher',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.6))),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.6), size: 18),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: theme.colorScheme.surfaceContainerLow,
          shape: CircleBorder(side: BorderSide(color: color.withValues(alpha: 0.4), width: 2)),
          elevation: 2,
          shadowColor: color.withValues(alpha: 0.3),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 68,
              height: 68,
              child: Icon(icon, color: color, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: theme.textTheme.labelLarge?.copyWith(color: color)),
      ],
    );
  }
}
