import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Karte im Tinder-Stil: nach rechts = höher, nach links = niedriger.
class SwipeCard extends StatefulWidget {
  const SwipeCard({super.key, required this.child, required this.onSwiped});

  final Widget child;
  final void Function(bool right) onSwiped;

  @override
  State<SwipeCard> createState() => SwipeCardState();
}

class SwipeCardState extends State<SwipeCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  Offset _drag = Offset.zero;
  Animation<Offset>? _anim;
  bool _leaving = false;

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

  /// Löst einen Swipe per Button aus.
  void swipe(bool right) => _flyOut(right);

  void _animateTo(Offset target, {VoidCallback? then}) {
    _anim = Tween(begin: _drag, end: target)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward(from: 0).whenComplete(() => then?.call());
  }

  void _flyOut(bool right) {
    if (_leaving) return;
    _leaving = true;
    HapticFeedback.mediumImpact();
    final width = MediaQuery.of(context).size.width;
    _animateTo(Offset((right ? 1.5 : -1.5) * width, _drag.dy + 40), then: () {
      widget.onSwiped(right);
      // Die Karte wird für den nächsten Vergleich wiederverwendet.
      setState(() {
        _drag = Offset.zero;
        _leaving = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final t = (_drag.dx / (width * 0.4)).clamp(-1.0, 1.0);
    return GestureDetector(
      onPanUpdate: (d) {
        if (!_leaving) setState(() => _drag += d.delta);
      },
      onPanEnd: (d) {
        if (_leaving) return;
        final v = d.velocity.pixelsPerSecond.dx;
        if (_drag.dx.abs() > width * 0.28 || v.abs() > 900) {
          _flyOut((_drag.dx + v * 0.1) > 0);
        } else {
          _animateTo(Offset.zero);
        }
      },
      child: Transform.translate(
        offset: _drag,
        child: Transform.rotate(
          angle: t * math.pi / 14,
          child: Stack(
            children: [
              widget.child,
              Positioned.fill(child: _Stamp(t: t)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    if (t.abs() < 0.05) return const SizedBox.shrink();
    final right = t > 0;
    final color = right ? const Color(0xFF2E9E6E) : const Color(0xFFE0574F);
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: color.withValues(alpha: 0.12 * t.abs()),
        ),
        alignment: right ? Alignment.topLeft : Alignment.topRight,
        padding: const EdgeInsets.all(24),
        child: Opacity(
          opacity: t.abs(),
          child: Transform.rotate(
            angle: right ? -0.25 : 0.25,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                right ? 'HÖHER' : 'NIEDRIGER',
                style: TextStyle(
                  color: color,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
