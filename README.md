# Fertig
Eine App, die dir hilft, deine Langzeitziele endlich fertigzustellen.

For now this is only an app for the creator.

## Regeln
- **Wochenziel:** Eine Woche (Mo–So) ist geschafft, wenn du **1 ganzes Langzeitziel ODER 3 Unterpunkte** abschließt.
- **Wochenfokus ist optional:** Du kannst festlegen, woran du nächste Woche arbeitest, musst aber nicht.
- **Kein Nachplanen:** Ein Wochenfokus kann nur für die *nächste* Woche festgelegt werden. Ab Montag ist er gesperrt.
- **Kein Schummeln:** Abschlüsse lassen sich nur innerhalb derselben Woche rückgängig machen.

## Tabs
Woche (Fortschritt + Fokus) · Ziele (Langzeitziele & Unterpunkte) · Planen (nächste Woche) · Verlauf (Serie & vergangene Wochen)

## Entwicklung
Flutter (iOS & Android), Daten lokal via `shared_preferences`.
```
flutter pub get
flutter test
flutter run
```
Die Regeln liegen in `lib/logic/week_rules.dart`.
