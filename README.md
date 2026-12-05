# Fertig
Eine App, die dir hilft, deine Langzeitziele endlich fertigzustellen.

For now this is only an app for the creator.

## Regeln
- **Wochenziel:** Eine Woche (Mo–So) ist geschafft, wenn du **1 ganzes Langzeitziel ODER 3 Unterpunkte** abschließt.
- **Alle Ziele sind im Spiel:** Kein Wochenplan nötig – jedes offene Ziel zählt.
- **Kein Schummeln:** Abschlüsse lassen sich nur innerhalb derselben Woche rückgängig machen.

## Tabs
- **Woche** – Fortschritt, Serie und „Als Nächstes“: die nächsten Schritte deiner wichtigsten Ziele.
- **Ziele** – Langzeitziele mit Unterpunkten, Filter nach Kategorie, Kategorien verwalten.
- **Prio** – Rangliste. Neue Ziele per Swipe einordnen: rechts = höher, links = niedriger
  (binäre Suche, ~log₂(n) Swipes pro Ziel). Feinjustieren per Drag & Drop.
- **Verlauf** – Serie, Wochen-Kette und vergangene Wochen.

## Entwicklung
Flutter (iOS & Android), Daten lokal via `shared_preferences`.
```
flutter pub get
flutter test
flutter run
flutter run --dart-define=DEMO=true   # mit Beispieldaten (überschreibt lokale Daten!)
```
Regeln: `lib/logic/week_rules.dart` · Swipe-Ranking: `lib/logic/ranking.dart`
