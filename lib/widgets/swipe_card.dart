import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Wisch-Karte: nach rechts = wichtiger (ja), nach links = weniger wichtig (nein).
class SwipeCard extends StatefulWidget {
  const SwipeCard({super.key, required this.child, required this.onSwiped});

  final Widget child;
  final void Function(bool right) onSwiped;

  @override
  State<SwipeCard> createState() => SwipeCardState();
}

class SwipeCardState extends State<SwipeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  Offset _drag = Offset.zero;
  Animation<Offset>? _anim;
  bool _leaving = false;
  bool _pastThreshold = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() => setState(() => _drag = _anim!.value));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double get _threshold => MediaQuery.of(context).size.width * 0.28;

  void _animateTo(
    Offset target, {
    VoidCallback? then,
    Curve curve = Curves.easeOutCubic,
  }) {
    _anim = Tween(
      begin: _drag,
      end: target,
    ).animate(CurvedAnimation(parent: _ctrl, curve: curve));
    _ctrl.forward(from: 0).whenComplete(() => then?.call());
  }

  void _flyOut(bool right) {
    if (_leaving) return;
    _leaving = true;
    HapticFeedback.mediumImpact();
    final width = MediaQuery.of(context).size.width;
    _animateTo(
      Offset((right ? 1.6 : -1.6) * width, _drag.dy + 60),
      then: () {
        widget.onSwiped(right);
        // Die Karte wird für den nächsten Vergleich wiederverwendet.
        setState(() {
          _drag = Offset.zero;
          _leaving = false;
          _pastThreshold = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final t = (_drag.dx / _threshold).clamp(-1.0, 1.0);
    return GestureDetector(
      onPanUpdate: (d) {
        if (_leaving) return;
        setState(() => _drag += d.delta);
        // Leichtes Feedback, sobald die Schwelle überschritten ist.
        final past = _drag.dx.abs() > _threshold;
        if (past != _pastThreshold) {
          _pastThreshold = past;
          if (past) HapticFeedback.selectionClick();
        }
      },
      onPanEnd: (d) {
        if (_leaving) return;
        final v = d.velocity.pixelsPerSecond.dx;
        if (_drag.dx.abs() > _threshold || v.abs() > 900) {
          _flyOut((_drag.dx + v * 0.1) > 0);
        } else {
          _pastThreshold = false;
          _animateTo(Offset.zero, curve: Curves.easeOutBack);
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: _drag,
            child: Transform.rotate(
              angle: (_drag.dx / width) * math.pi / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  widget.child,
                  _Tint(t: t),
                ],
              ),
            ),
          ),
          // Bleibt fest in der Mitte, während die Karte wegfliegt.
          _Verdict(t: t),
        ],
      ),
    );
  }
}

/// Farbschleier über der Karte.
class _Tint extends StatelessWidget {
  const _Tint({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    if (t.abs() < 0.02) return const SizedBox.shrink();
    final color = t > 0 ? AppColors.accent : const Color(0xFF6E6E6E);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: color.withValues(alpha: 0.6 * t.abs()),
        ),
      ),
    );
  }
}

/// Großes, zentriertes „Ja“ / „Nein“.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final a = t.abs();
    if (a < 0.02) return const SizedBox.shrink();
    final yes = t > 0;
    final color = yes ? AppColors.accent : const Color(0xFF6E6E6E);
    final full = a >= 1;

    return IgnorePointer(
      child: Center(
        child: Opacity(
          opacity: Curves.easeOut.transform(a),
          child: Transform.scale(
            scale:
                0.7 + 0.3 * Curves.easeOutBack.transform(a) + (full ? 0.05 : 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    yes ? CupertinoIcons.checkmark_alt : CupertinoIcons.xmark,
                    size: 44,
                    color: color,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    yes ? 'Ja' : 'Nein',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
