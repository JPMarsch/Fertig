// Kleine deutsche Datumsformatierung ohne zusätzliche Abhängigkeiten.

int isoWeekNumber(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  // Donnerstag derselben ISO-Woche bestimmt das Jahr.
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final firstDay = DateTime.utc(thursday.year, 1, 1);
  return (thursday.difference(firstDay).inDays ~/ 7) + 1;
}

String shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.';

String weekLabel(DateTime weekStart) {
  final end = DateTime(weekStart.year, weekStart.month, weekStart.day + 6);
  return 'KW ${isoWeekNumber(weekStart)} · ${shortDate(weekStart)}–${shortDate(end)}';
}

const _weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

String dayAndDate(DateTime d) => '${_weekdays[d.weekday - 1]}, ${shortDate(d)}';

/// Verbleibende Tage der laufenden Woche inkl. heute.
int daysLeftInWeek(DateTime now) => 8 - now.weekday;
