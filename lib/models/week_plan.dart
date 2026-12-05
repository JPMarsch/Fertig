/// Ein Eintrag im Wochenplan: entweder ein ganzes Ziel (subtaskId == null)
/// oder ein einzelner Unterpunkt eines Ziels.
class PlanItem {
  const PlanItem({required this.goalId, this.subtaskId});

  final String goalId;
  final String? subtaskId;

  bool get isWholeGoal => subtaskId == null;

  String get key => subtaskId == null ? 'g:$goalId' : 's:$goalId:$subtaskId';

  @override
  bool operator ==(Object other) => other is PlanItem && other.key == key;

  @override
  int get hashCode => key.hashCode;

  Map<String, dynamic> toJson() => {'goalId': goalId, 'subtaskId': subtaskId};

  factory PlanItem.fromJson(Map<String, dynamic> json) => PlanItem(
        goalId: json['goalId'] as String,
        subtaskId: json['subtaskId'] as String?,
      );
}

/// Der (optionale) Fokus für eine Woche. Darf nur geändert werden,
/// solange die Woche noch nicht begonnen hat.
class WeekPlan {
  WeekPlan({required this.weekStart, List<PlanItem>? items})
      : items = items ?? [];

  /// Montag 00:00 (lokale Zeit) der geplanten Woche.
  final DateTime weekStart;
  final List<PlanItem> items;

  Map<String, dynamic> toJson() => {
        'weekStart': weekStart.toIso8601String(),
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory WeekPlan.fromJson(Map<String, dynamic> json) => WeekPlan(
        weekStart: DateTime.parse(json['weekStart'] as String),
        items: ((json['items'] as List?) ?? [])
            .map((e) => PlanItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
