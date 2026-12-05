/// Eine Kategorie, in die Ziele eingeordnet werden (z. B. Gesundheit, Karriere).
class GoalCategory {
  GoalCategory({required this.id, required this.name, required this.colorValue});

  final String id;
  String name;
  int colorValue;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': colorValue};

  factory GoalCategory.fromJson(Map<String, dynamic> json) => GoalCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        colorValue: json['color'] as int,
      );
}
