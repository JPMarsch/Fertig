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

## Wichtigkeits-Score (0–100 ⚡)
Jedes offene Ziel bekommt Punkte aus zwei Quellen:
- **Rang** (bis 65 Punkte): Platz 1 bekommt alle, nach hinten linear weniger. Nicht eingeordnet = 32,5.
- **Dauer** (bis 35 Punkte): je länger ein Ziel schon eingetragen ist, desto mehr –
  sättigend (1 Woche ≈ 10, 3 Wochen ≈ 22, 6 Wochen ≈ 30 Punkte).

So rutscht ein Ziel, das lange liegen bleibt, langsam nach oben. „Als Nächstes“ und die Zielliste
sind nach Score sortiert, die Rangliste bleibt deine manuelle Reihenfolge.
- **Analyse** – Kennzahlen (Serie, Erfolgsquote, Median-Liegezeit, Offenes), Abschlüsse pro Woche
  mit Wochenziel-Linie, Liegezeit (n · Median · Ø · P90 + Histogramm),
  Kategorien-Tabelle, Abschlüsse nach Wochentag und das Wochen-Protokoll.
  Liegezeit = Anlage bis Abhaken; Unterpunkte ohne Anlagedatum (ältere Daten) zählen ab Anlage des Ziels.

## Entwicklung
Flutter (iOS & Android), Daten lokal via `shared_preferences`.
```
flutter pub get
flutter test
flutter run
flutter run --dart-define=DEMO=true   # mit Beispieldaten (überschreibt lokale Daten!)
```
Regeln: `lib/logic/week_rules.dart` · Swipe-Ranking: `lib/logic/ranking.dart` · Score: `lib/logic/scoring.dart` · Analyse: `lib/logic/analytics.dart`
