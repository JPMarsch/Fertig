/// Priorisierung per Swipe: jedes neue Ziel wird per binärer Suche in die
/// bestehende Rangliste einsortiert. Pro Ziel braucht es nur ~log2(n) Swipes.
///
/// Index 0 der Rangliste ist die höchste Priorität.
class RankingSession {
  RankingSession({required List<String> ranked, required List<String> toRank})
      : ranked = List.of(ranked),
        _pending = List.of(toRank),
        total = toRank.length {
    _next();
  }

  final List<String> ranked;
  final List<String> _pending;
  final int total;

  String? _current;
  int _lo = 0;
  int _hi = 0;

  /// Das Ziel, das gerade eingeordnet wird (null = fertig).
  String? get current => _current;

  /// Das Ziel, mit dem gerade verglichen wird.
  String? get opponent => _current == null ? null : ranked[(_lo + _hi) ~/ 2];

  bool get isDone => _current == null;

  /// Wie viele Ziele bereits fertig eingeordnet sind.
  int get placed => total - _pending.length - (_current == null ? 0 : 1);

  /// [higher] = true: [current] ist wichtiger als [opponent] (Swipe rechts).
  void answer({required bool higher}) {
    if (_current == null) return;
    final mid = (_lo + _hi) ~/ 2;
    if (higher) {
      _hi = mid;
    } else {
      _lo = mid + 1;
    }
    if (_lo >= _hi) _place();
  }

  void _place() {
    ranked.insert(_lo, _current!);
    _next();
  }

  void _next() {
    // Ziele ohne Vergleichspartner landen direkt in der Liste.
    while (_pending.isNotEmpty) {
      _current = _pending.removeAt(0);
      _lo = 0;
      _hi = ranked.length;
      if (_lo < _hi) return;
      ranked.insert(0, _current!);
    }
    _current = null;
  }
}
