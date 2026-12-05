import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Kleine farbige Kategorie-Pille.
class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.category, this.onDark = false});

  final GoalCategory category;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = Color(category.colorValue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.18) : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        category.name,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: onDark ? Colors.white : color,
              fontWeight: FontWeight.w700,
            ),
      ),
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
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c.toARGB32()
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: _color == c.toARGB32()
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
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
              leading: const Icon(Icons.block_rounded),
              title: const Text('Keine'),
              trailing: current == null ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(ctx, (id: null)),
            ),
            for (final c in state.categories)
              ListTile(
                leading: CircleAvatar(radius: 10, backgroundColor: Color(c.colorValue)),
                title: Text(c.name),
                trailing: current == c.id ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(ctx, (id: c.id)),
              ),
            ListTile(
              leading: Icon(Icons.add_rounded, color: theme.colorScheme.primary),
              title: Text('Neue Kategorie',
                  style: TextStyle(color: theme.colorScheme.primary)),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Ordne deine Ziele in Lebensbereiche ein.',
                  style: theme.textTheme.bodySmall),
            ),
            for (final c in state.categories)
              ListTile(
                leading: CircleAvatar(radius: 10, backgroundColor: Color(c.colorValue)),
                title: Text(c.name),
                subtitle: Text(
                    '${state.goals.where((g) => g.categoryId == c.id).length} Ziele'),
                onTap: () => showCategoryEditor(ctx, existing: c),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Löschen',
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: ctx,
                      builder: (d) => AlertDialog(
                        title: Text('„${c.name}“ löschen?'),
                        content: const Text(
                            'Die Ziele bleiben erhalten und sind danach ohne Kategorie.'),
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
              child: FilledButton.icon(
                onPressed: () => showCategoryEditor(ctx),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Kategorie anlegen'),
              ),
            ),
          ],
        ),
      );
    },
  );
}
