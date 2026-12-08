import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/goal.dart';
import '../state/app_state.dart';
import '../theme.dart';

void _lockedMessage(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(
      content: Text('Vergangene Wochen sind gesperrt.'),
    ));
}

/// Zeigt eine kleine Feier, wenn die Woche durch diesen Abschluss geschafft wurde.
Future<void> _celebrateIfWon(BuildContext context, bool wasSuccess) async {
  final state = context.read<AppState>();
  if (wasSuccess || !state.currentWeek.isSuccess) return;
  HapticFeedback.heavyImpact();
  await showDialog<void>(
    context: context,
    builder: (ctx) => const _CelebrationDialog(),
  );
}

/// Hakt einen Unterpunkt ab bzw. öffnet ihn wieder (nur in derselben Woche).
void toggleSubtask(BuildContext context, Subtask sub) {
  final state = context.read<AppState>();
  if (!sub.isDone) {
    final was = state.currentWeek.isSuccess;
    HapticFeedback.lightImpact();
    state.completeSubtask(sub);
    _celebrateIfWon(context, was);
  } else if (!state.reopenSubtask(sub)) {
    _lockedMessage(context);
  }
}

/// Schließt ein Ziel ab (mit Rückfrage) bzw. öffnet es wieder (nur in derselben Woche).
Future<void> toggleGoal(BuildContext context, Goal goal) async {
  final state = context.read<AppState>();
  if (goal.isDone) {
    if (!state.reopenGoal(goal)) _lockedMessage(context);
    return;
  }
  final open = goal.subtasks.length - goal.doneSubtaskCount;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Ziel abschließen?'),
      content: open > 0 ? Text('Noch $open offene Unterpunkte.') : null,
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Fertig!')),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    final was = state.currentWeek.isSuccess;
    state.completeGoal(goal);
    await _celebrateIfWon(context, was);
  }
}

class _CelebrationDialog extends StatelessWidget {
  const _CelebrationDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final streak = context.read<AppState>().streak;
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 36, 28, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent,
                ),
                child: const Icon(CupertinoIcons.checkmark, size: 34, color: Colors.white),
              ),
            ),
            const SizedBox(height: 20),
            Text('Woche geschafft', style: theme.textTheme.headlineSmall),
            if (streak > 1) ...[
              const SizedBox(height: 4),
              Text('$streak× in Folge',
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.muted)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Weiter'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animierter Abhak-Kreis.
class DoneCheck extends StatelessWidget {
  const DoneCheck({super.key, required this.done, required this.onTap, this.color});

  final bool done;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.accent;
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Wieder öffnen' : 'Erledigt',
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 18, 10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? c : Colors.transparent,
              border: Border.all(color: done ? c : context.muted, width: 1.5),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
              child: done
                  ? const Icon(CupertinoIcons.checkmark,
                      key: ValueKey(true), size: 13, color: Colors.white)
                  : const SizedBox(key: ValueKey(false)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fragt einen einzeiligen Text ab.
Future<String?> askText(BuildContext context,
    {required String title, String initial = '', String hint = ''}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Abbrechen')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('OK')),
      ],
    ),
  );
  controller.dispose();
  return result;
}
