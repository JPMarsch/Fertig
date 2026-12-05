import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/goal.dart';
import '../state/app_state.dart';

void _lockedMessage(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(
      content: Text('Abschlüsse aus vergangenen Wochen bleiben bestehen.'),
    ));
}

/// Hakt einen Unterpunkt ab bzw. öffnet ihn wieder (nur in derselben Woche).
void toggleSubtask(BuildContext context, Subtask sub) {
  final state = context.read<AppState>();
  if (!sub.isDone) {
    state.completeSubtask(sub);
  } else if (!state.reopenSubtask(sub)) {
    _lockedMessage(context);
  }
}

/// Schließt ein Ziel ab (mit Rückfrage, falls noch Unterpunkte offen sind)
/// bzw. öffnet es wieder (nur in derselben Woche).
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
      content: Text(open > 0
          ? '„${goal.title}“ hat noch $open offene Unterpunkte. Trotzdem als fertig markieren?'
          : '„${goal.title}“ als fertig markieren?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Abbrechen')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Fertig!')),
      ],
    ),
  );
  if (ok == true) state.completeGoal(goal);
}

class DoneCheck extends StatelessWidget {
  const DoneCheck({super.key, required this.done, required this.onTap, this.big = false});

  final bool done;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onTap,
      iconSize: big ? 30 : 24,
      tooltip: done ? 'Wieder öffnen' : 'Erledigt',
      icon: Icon(
        done ? Icons.check_circle : Icons.radio_button_unchecked,
        color: done ? scheme.primary : scheme.outline,
      ),
    );
  }
}

/// Fragt einen einzeiligen Text ab.
Future<String?> askText(BuildContext context,
    {required String title, String initial = '', String hint = ''}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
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
        FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('OK')),
      ],
    ),
  );
}
