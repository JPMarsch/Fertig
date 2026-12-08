/// Ein Unterpunkt eines Langzeitziels.
class Subtask {
  Subtask({
    required this.id,
    required this.title,
    this.createdAt,
    this.completedAt,
  });

  final String id;
  String title;

  /// Wann der Unterpunkt angelegt wurde (null bei älteren Daten).
  final DateTime? createdAt;
  DateTime? completedAt;

  bool get isDone => completedAt != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory Subtask.fromJson(Map<String, dynamic> json) => Subtask(
        id: json['id'] as String,
        title: json['title'] as String,
        createdAt: _parseDate(json['createdAt']),
        completedAt: _parseDate(json['completedAt']),
      );
}

/// Ein Langzeitziel mit optionalen Unterpunkten.
class Goal {
  Goal({
    required this.id,
    required this.title,
    required this.createdAt,
    this.note = '',
    this.categoryId,
    this.completedAt,
    List<Subtask>? subtasks,
  }) : subtasks = subtasks ?? [];

  final String id;
  String title;
  String note;
  String? categoryId;
  final DateTime createdAt;
  DateTime? completedAt;
  final List<Subtask> subtasks;

  bool get isDone => completedAt != null;

  int get doneSubtaskCount => subtasks.where((s) => s.isDone).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'categoryId': categoryId,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
      };

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
        id: json['id'] as String,
        title: json['title'] as String,
        note: (json['note'] as String?) ?? '',
        categoryId: json['categoryId'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        completedAt: _parseDate(json['completedAt']),
        subtasks: ((json['subtasks'] as List?) ?? [])
            .map((e) => Subtask.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.parse(value) : null;
