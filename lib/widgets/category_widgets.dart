import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Kategorie als kleiner Punkt + Name.
class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.category, this.onDark = false});

  final GoalCategory category;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? Colors.white.withValues(alpha: 0.7) : context.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: Color(category.colorValue), shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            category.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
          ),
        ),
      ],
    );
  }
}

/// Dialog zum Anlegen/Bearbeiten einer Kategorie. Gibt die Kategorie zurück.
Future<GoalCategory?> showCategoryEditor(BuildContext context, {GoalCategory? existing}) {
  return showDialog<GoalCategory>(
    context: context,
    builder: (_) => _CategoryEditor(existing: existing),
  );
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({this.existing});

  final GoalCategory? existing;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late int _color = widget.existing?.colorValue ??
      AppColors.goalPalette[context.read<AppState>().categories.length %
              AppColors.goalPalette.length]
          .toARGB32();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) return;
    final state = context.read<AppState>();
    final existing = widget.existing;
    if (existing != null) {
      state.updateCategory(existing, name: _name.text, colorValue: _color);
      Navigator.pop(context, existing);
    } else {
      Navigator.pop(context, state.addCategory(_name.text, _color));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Neue Kategorie' : 'Kategorie bearbeiten'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'z. B. Gesundheit'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in AppColors.goalPalette)
                GestureDetector(
                  onTap: () => setState(() => _color = c.toARGB32()),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c.toARGB32()
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: _color == c.toARGB32()
                        ? const Icon(CupertinoIcons.checkmark, color: Colors.white, size: 16)
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
        TextButton(onPressed: _save, child: const Text('Speichern')),
      ],
    );
  }
}

/// Auswahl einer Kategorie (inkl. „Keine“ und „Neue Kategorie“).
/// Gibt null zurück, wenn abgebrochen wurde; sonst ({id}) mit id == null für „Keine“.
Future<({String? id})?> pickCategory(BuildContext context, {String? current}) {
  return showModalBottomSheet<({String? id})>(
    context: context,
    builder: (ctx) {
      final state = ctx.watch<AppState>();
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Kategorie', style: theme.textTheme.headlineSmall),
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.minus_circle, size: 20),
              title: const Text('Keine'),
              trailing: current == null ? const Icon(CupertinoIcons.checkmark, size: 18) : null,
              onTap: () => Navigator.pop(ctx, (id: null)),
            ),
            for (final c in state.categories)
              ListTile(
                leading: CircleAvatar(radius: 5, backgroundColor: Color(c.colorValue)),
                title: Text(c.name),
                trailing: current == c.id ? const Icon(CupertinoIcons.checkmark, size: 18) : null,
                onTap: () => Navigator.pop(ctx, (id: c.id)),
              ),
            ListTile(
              leading: const Icon(CupertinoIcons.add, size: 20),
              title: const Text('Neue Kategorie'),
              onTap: () async {
                final c = await showCategoryEditor(ctx);
                if (c != null && ctx.mounted) Navigator.pop(ctx, (id: c.id));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

/// Bottom Sheet zum Verwalten aller Kategorien.
Future<void> showCategoryManager(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final state = ctx.watch<AppState>();
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text('Kategorien', style: theme.textTheme.headlineSmall),
            ),
            for (final c in state.categories)
              ListTile(
                leading: CircleAvatar(radius: 5, backgroundColor: Color(c.colorValue)),
                title: Text(c.name),
                subtitle: Text(
                    '${state.goals.where((g) => g.categoryId == c.id).length} Ziele'),
                onTap: () => showCategoryEditor(ctx, existing: c),
                trailing: IconButton(
                  icon: Icon(CupertinoIcons.trash, size: 18, color: context.muted),
                  tooltip: 'Löschen',
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: ctx,
                      builder: (d) => AlertDialog(
                        title: Text('„${c.name}“ löschen?'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(d, false),
                              child: const Text('Abbrechen')),
                          TextButton(
                              onPressed: () => Navigator.pop(d, true),
                              child: const Text('Löschen')),
                        ],
                      ),
                    );
                    if (ok == true) state.deleteCategory(c);
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                onPressed: () => showCategoryEditor(ctx),
                child: const Text('Neue Kategorie'),
              ),
            ),
          ],
        ),
      );
    },
  );
}
