import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Darstellung eines einzelnen Balkens.
enum BarStyle {
  /// Gefüllt in Vordergrundfarbe.
  solid,

  /// Nur Umriss (z. B. Woche nicht geschafft).
  hollow,

  /// Gefüllt im Akzent (Hervorhebung).
  accent,
}

class BarDatum {
  const BarDatum({
    required this.value,
    required this.label,
    required this.tooltip,
    this.style = BarStyle.solid,
    this.outlined = false,
  });

  final double value;
  final String label;
  final String tooltip;
  final BarStyle style;

  /// Zusätzlicher Akzent-Rahmen (z. B. laufende Woche).
  final bool outlined;
}

/// Säulendiagramm mit dezenter y-Achse, optionaler Referenzlinie und
/// Tap-Tooltips. Nullwerte bleiben als flache Umriss-Säule sichtbar.
class ColumnChart extends StatelessWidget {
  const ColumnChart({
    super.key,
    required this.data,
    this.height = 150,
    this.reference,
    this.referenceLabel,
    this.showValues = false,
  });

  final List<BarDatum> data;
  final double height;
  final double? reference;
  final String? referenceLabel;

  /// Werte über den Säulen anzeigen (nur bei wenigen Säulen sinnvoll).
  final bool showValues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final axis = theme.textTheme.labelSmall?.copyWith(
      color: context.muted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final maxValue = [
      ...data.map((d) => d.value),
      reference ?? 0,
      1.0,
    ].reduce(math.max);
    final top = _niceCeil(maxValue);
    const axisWidth = 24.0;
    const valueSpace = 22.0;

    return Column(
      children: [
        SizedBox(
          height: height,
          child: LayoutBuilder(builder: (context, c) {
            final plotH = height - (showValues ? valueSpace : 4);
            double y(double v) => plotH * (1 - v / top) + (showValues ? valueSpace : 4);
            final plotW = c.maxWidth - axisWidth;
            final slot = plotW / data.length;
            final barW = math.min(28.0, slot * 0.62);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Raster + y-Achse: 0, Mitte, oben.
                for (final v in [0.0, top / 2, top])
                  Positioned(
                    left: 0,
                    right: 0,
                    top: y(v) - 7,
                    child: Row(
                      children: [
                        SizedBox(
                          width: axisWidth - 6,
                          child: Text(_fmt(v), textAlign: TextAlign.right, style: axis),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Container(
                            height: v == 0 ? 1 : 0.5,
                            color: v == 0 ? context.muted.withValues(alpha: 0.6) : context.line,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Referenzlinie (z. B. Wochenziel).
                if (reference != null)
                  Positioned(
                    left: axisWidth,
                    right: 0,
                    top: y(reference!) - 0.75,
                    child: _Dashed(color: AppColors.accent),
                  ),
                if (reference != null && referenceLabel != null)
                  Positioned(
                    right: 0,
                    top: y(reference!) - 16,
                    child: Text(referenceLabel!,
                        style: axis?.copyWith(color: AppColors.accent)),
                  ),
                // Säulen.
                for (final (i, d) in data.indexed)
                  Positioned(
                    left: axisWidth + slot * i + (slot - barW) / 2,
                    width: barW,
                    top: 0,
                    bottom: height - y(0),
                    child: Tooltip(
                      message: d.tooltip,
                      triggerMode: TooltipTriggerMode.tap,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (showValues)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(_fmt(d.value),
                                  style: axis?.copyWith(color: context.ink)),
                            ),
                          _Bar(
                            height: math.max(3, y(0) - y(d.value)),
                            style: d.value == 0 ? BarStyle.hollow : d.style,
                            outlined: d.outlined,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: axisWidth),
            for (final d in data)
              Expanded(
                child: Text(d.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: axis),
              ),
          ],
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.style, required this.outlined});

  final double height;
  final BarStyle style;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        color: switch (style) {
          BarStyle.solid => context.ink,
          BarStyle.accent => AppColors.accent,
          BarStyle.hollow => Colors.transparent,
        },
        border: outlined
            ? Border.all(color: AppColors.accent, width: 1.5)
            : style == BarStyle.hollow
                ? Border.all(color: outline, width: 1.2)
                : null,
      ),
    );
  }
}

class _Dashed extends StatelessWidget {
  const _Dashed({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 1.5,
        child: LayoutBuilder(
          builder: (_, c) => Row(
            children: [
              for (var i = 0; i < c.maxWidth / 7; i++)
                Container(
                  width: 4,
                  height: 1.5,
                  margin: const EdgeInsets.only(right: 3),
                  color: color,
                ),
            ],
          ),
        ),
      );
}

/// Kleine Legende: Kästchen + Text.
class LegendItem extends StatelessWidget {
  const LegendItem({super.key, required this.label, required this.style, this.dashed = false});

  final String label;
  final BarStyle style;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dashed)
          const SizedBox(width: 14, child: _Dashed(color: AppColors.accent))
        else
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: switch (style) {
                BarStyle.solid => context.ink,
                BarStyle.accent => AppColors.accent,
                BarStyle.hollow => Colors.transparent,
              },
              border: style == BarStyle.hollow
                  ? Border.all(color: theme.colorScheme.outline, width: 1.2)
                  : null,
            ),
          ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: context.muted)),
      ],
    );
  }
}

double _niceCeil(double v) {
  if (v <= 1) return 1;
  if (v <= 2) return 2;
  if (v <= 4) return 4;
  final mag = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
  for (final m in [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (v <= m * mag) {
      final t = m * mag;
      // Gerade Werte, damit die Mittellinie ganzzahlig ist.
      return t.round().isOdd ? t + 1 : t;
    }
  }
  return v;
}

String _fmt(double v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
