import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/analytics.dart';
import '../logic/format.dart';
import '../logic/week_rules.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

/// Analyse: Wochen, Liegezeiten, offene Ziele, Kategorien, Wochentage.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final a = Analytics(state.goals, state.now);
    final pastWeeks = state.pastWeeks;
    final successes = pastWeeks.where((w) => w.isSuccess).length;
    final lead = a.leadTime();
    final note = theme.textTheme.labelSmall?.copyWith(color: context.muted, height: 1.4);

    if (state.goals.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analyse')),
        body: const Center(
          child: EmptyState(icon: CupertinoIcons.chart_bar, title: 'Noch keine Daten'),
        ),
      );
    }

    final weeks = a.weeks();
    final hist = a.leadHistogram;
    final open = a.openByAge;
    final cats = a.byCategory([for (final c in state.categories) c.id]);
    final weekday = a.byWeekday;
    final maxWeekday = weekday.reduce((x, y) => x > y ? x : y);

    return Scaffold(
      appBar: AppBar(title: const Text('Analyse')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          // ------------------------------------------------ Kennzahlen
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.9,
            children: [
              _Kpi(
                value: '${state.streak}',
                unit: state.streak == 1 ? 'Woche' : 'Wochen',
                label: 'Aktuelle Serie',
                accent: true,
              ),
              _Kpi(
                value: pastWeeks.isEmpty ? '–' : '${(successes * 100 / pastWeeks.length).round()}',
                unit: '%',
                label: 'Erfolgsquote · $successes von ${pastWeeks.length} Wo.',
              ),
              _Kpi(
                value: formatDays(lead.median).split(' ').first,
                unit: lead.isEmpty ? '' : formatDays(lead.median).split(' ').last,
                label: 'Median-Liegezeit · n = ${lead.n}',
              ),
              _Kpi(
                value: '${open.length}',
                unit: 'offen',
                label: '${a.openSubtaskCount} Unterpunkte offen',
              ),
            ],
          ),

          // ------------------------------------------------ Wochen
          const SectionHeader('Abschlüsse pro Woche'),
          Group(
            padding: const EdgeInsets.fromLTRB(12, 18, 16, 14),
            children: [
              ColumnChart(
                data: [
                  for (final w in weeks)
                    BarDatum(
                      value: w.total.toDouble(),
                      label: '${isoWeekNumber(w.weekStart)}',
                      tooltip: '${weekLabel(w.weekStart)}\n'
                          '${w.subtasks} Unterpunkte · ${w.goals} Ziele'
                          '${w.success ? ' · geschafft' : ''}',
                      style: w.success ? BarStyle.solid : BarStyle.hollow,
                      outlined: w.isCurrent,
                    ),
                ],
                reference: subtasksNeeded.toDouble(),
                referenceLabel: 'Ziel $subtasksNeeded',
              ),
              Padding(
                padding: const EdgeInsets.only(top: 14, left: 12),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    const LegendItem(label: 'geschafft', style: BarStyle.solid),
                    const LegendItem(label: 'nicht geschafft', style: BarStyle.hollow),
                    _CurrentWeekLegend(),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'x-Achse: Kalenderwoche. Ein ganzes Ziel erfüllt die Woche auch unter der Linie.',
              style: note,
            ),
          ),

          // ------------------------------------------------ Liegezeit
          const SectionHeader('Liegezeit bis zum Abschluss'),
          Group(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              _StatTable(rows: [
                ('Alle', lead),
                ('Unterpunkte', a.leadTime(goalsOnly: false)),
                ('Ganze Ziele', a.leadTime(goalsOnly: true)),
              ]),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: ColumnChart(
                  height: 120,
                  showValues: true,
                  data: [
                    for (final b in hist)
                      BarDatum(
                        value: b.count.toDouble(),
                        label: b.label,
                        tooltip: '${b.count} Abschlüsse mit Liegezeit ${b.label}',
                      ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Liegezeit = Tage von der Anlage bis zum Abhaken. P90: 90 % waren schneller.'
              '${a.hasEstimatedStarts ? ' Ältere Unterpunkte ohne Anlagedatum zählen ab Anlage des Ziels.' : ''}',
              style: note,
            ),
          ),

          // ------------------------------------------------ Kategorien
          if (cats.isNotEmpty) ...[
            const SectionHeader('Kategorien'),
            Group(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              children: [_CategoryTable(stats: cats)],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                'Erledigt = abgehakte Unterpunkte + ganze Ziele. Ältestes = längste offene Liegezeit.',
                style: note,
              ),
            ),
          ],

          // ------------------------------------------------ Wochentage
          const SectionHeader('Abschlüsse nach Wochentag'),
          Group(
            padding: const EdgeInsets.fromLTRB(12, 16, 16, 14),
            children: [
              ColumnChart(
                height: 110,
                showValues: true,
                data: [
                  for (final (i, d) in const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'].indexed)
                    BarDatum(
                      value: weekday[i].toDouble(),
                      label: d,
                      tooltip: '${weekday[i]} Abschlüsse an einem $d',
                      style: weekday[i] == maxWeekday && maxWeekday > 0
                          ? BarStyle.accent
                          : BarStyle.solid,
                    ),
                ],
              ),
            ],
          ),

          // ------------------------------------------------ Protokoll
          if (pastWeeks.isNotEmpty) ...[
            const SectionHeader('Protokoll'),
            Group(children: [for (final w in pastWeeks) _WeekRow(week: w)]),
          ],
        ],
      ),
    );
  }
}

class _CurrentWeekLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              border: Border.all(color: AppColors.accent, width: 1.5),
            ),
          ),
          const SizedBox(width: 6),
          Text('laufende Woche',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.muted)),
        ],
      );
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.value, required this.unit, required this.label, this.accent = false});

  final String value;
  final String unit;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(color: context.fill, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: value,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: accent ? AppColors.accent : context.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              TextSpan(
                text: unit.isEmpty ? '' : ' $unit',
                style: theme.textTheme.labelLarge?.copyWith(color: context.muted),
              ),
            ]),
            maxLines: 1,
          ),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: context.muted)),
        ],
      ),
    );
  }
}

TextStyle? _head(BuildContext context) => Theme.of(context).textTheme.labelSmall?.copyWith(
      color: context.muted,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.4,
    );

TextStyle? _cell(BuildContext context, {bool strong = false}) =>
    Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: strong ? FontWeight.w600 : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

/// Tabelle: n, Median, Mittelwert, P90, Maximum.
class _StatTable extends StatelessWidget {
  const _StatTable({required this.rows});

  final List<(String, Summary)> rows;

  @override
  Widget build(BuildContext context) {
    TableRow row(List<String> cells, {bool head = false}) => TableRow(
          decoration: head
              ? BoxDecoration(border: Border(bottom: BorderSide(color: context.line)))
              : null,
          children: [
            for (final (i, c) in cells.indexed)
              Padding(
                padding: EdgeInsets.symmetric(vertical: head ? 6 : 8),
                child: Text(
                  c,
                  textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                  style: head ? _head(context) : _cell(context, strong: i == 2),
                ),
              ),
          ],
        );
    return Table(
      columnWidths: const {0: FlexColumnWidth(2.2)},
      children: [
        row(['', 'n', 'Median', 'Ø', 'P90'], head: true),
        for (final (label, s) in rows)
          row([label, '${s.n}', formatDays(s.median), formatDays(s.mean), formatDays(s.p90)]),
      ],
    );
  }
}

class _CategoryTable extends StatelessWidget {
  const _CategoryTable({required this.stats});

  final List<CategoryStat> stats;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final maxDone = stats.map((s) => s.done).fold(0, (a, b) => a > b ? a : b);
    final outline = Theme.of(context).colorScheme.outline;

    Widget right(String t, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(t, textAlign: TextAlign.right, style: _cell(context, strong: strong)),
        );

    return Table(
      columnWidths: const {0: FlexColumnWidth(2.4)},
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.line))),
          children: [
            for (final (i, h) in ['', 'Erledigt', 'Offen', 'Median', 'Ältestes'].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(h,
                    textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: _head(context)),
              ),
          ],
        ),
        for (final s in stats)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (s.categoryId != null) ...[
                          GoalDot(Color(state.categoryById(s.categoryId)!.colorValue), size: 6),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            state.categoryById(s.categoryId)?.name ?? 'Ohne',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _cell(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    // Anteil an den Abschlüssen, relativ zur stärksten Kategorie.
                    LayoutBuilder(
                      builder: (_, c) => Stack(children: [
                        Container(
                          height: 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(color: outline, width: 0.6),
                          ),
                        ),
                        Container(
                          height: 3,
                          width: maxDone == 0 ? 0 : c.maxWidth * s.done / maxDone,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: context.ink,
                          ),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
              right('${s.done}', strong: true),
              right('${s.openGoals}'),
              right(formatDays(s.lead.median)),
              right(s.oldestOpenDays == null ? '–' : formatDays(s.oldestOpenDays!.toDouble())),
            ],
          ),
      ],
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.week});

  final WeekResult week;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ok = week.isSuccess;
    final count = week.completedGoals.length + week.completedSubtasks.length;
    return ListTileTheme(
      horizontalTitleGap: 14,
      minLeadingWidth: 8,
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(left: 22, bottom: 8),
        leading: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ok ? context.ink : Colors.transparent,
            border: Border.all(color: ok ? context.ink : theme.colorScheme.outline, width: 1.5),
          ),
        ),
        minTileHeight: 52,
        title: Text(weekLabel(week.weekStart), style: theme.textTheme.bodyLarge),
        trailing: Text('$count',
            style: theme.textTheme.bodyMedium?.copyWith(
                color: context.muted, fontFeatures: const [FontFeature.tabularFigures()])),
        children: [
          if (count == 0)
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Nichts abgeschlossen',
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.muted)),
            ),
          for (final g in week.completedGoals) _Line(text: g.title, strong: true),
          for (final (_, s) in week.completedSubtasks) _Line(text: s.title),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.text, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: strong ? context.ink : context.muted,
                    fontWeight: strong ? FontWeight.w600 : null,
                  )),
        ),
      );
}
