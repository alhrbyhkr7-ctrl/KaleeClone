import 'meal_entry.dart';

class DailySummary {
  const DailySummary({
    required this.dateKey,
    required this.meals,
    required this.waterMl,
  });

  final String dateKey;
  final List<MealEntry> meals;
  final int waterMl;

  double get totalCalories =>
      meals.fold(0.0, (sum, meal) => sum + meal.calories);

  double get totalProtein =>
      meals.fold(0.0, (sum, meal) => sum + meal.protein);

  double get totalCarbs => meals.fold(0.0, (sum, meal) => sum + meal.carbs);

  double get totalFat => meals.fold(0.0, (sum, meal) => sum + meal.fat);
}

class WeightLogEntry {
  const WeightLogEntry({
    required this.id,
    required this.dateKey,
    required this.weightKg,
    required this.createdAt,
  });

  final String id;
  final String dateKey;
  final double weightKg;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'date_key': dateKey,
        'weight_kg': weightKg,
        'created_at': createdAt.toIso8601String(),
      };

  factory WeightLogEntry.fromMap(Map<String, Object?> map) {
    return WeightLogEntry(
      id: map['id'] as String,
      dateKey: map['date_key'] as String,
      weightKg: (map['weight_kg'] as num).toDouble(),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
