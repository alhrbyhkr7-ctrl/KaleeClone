enum MealType { breakfast, lunch, dinner, snack }

enum MealSource { aiPhoto, aiText, manual }

class MealEntry {
  const MealEntry({
    required this.id,
    required this.dateKey,
    required this.name,
    required this.mealType,
    required this.servingSize,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.healthTips,
    required this.source,
    required this.createdAt,
    this.imagePath,
    this.isFavorite = false,
  });

  final String id;
  final String dateKey;
  final String name;
  final MealType mealType;
  final String servingSize;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String healthTips;
  final MealSource source;
  final DateTime createdAt;
  final String? imagePath;
  final bool isFavorite;

  MealEntry copyWith({
    String? id,
    String? dateKey,
    String? name,
    MealType? mealType,
    String? servingSize,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    String? healthTips,
    MealSource? source,
    DateTime? createdAt,
    String? imagePath,
    bool? isFavorite,
  }) {
    return MealEntry(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      name: name ?? this.name,
      mealType: mealType ?? this.mealType,
      servingSize: servingSize ?? this.servingSize,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      healthTips: healthTips ?? this.healthTips,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      imagePath: imagePath ?? this.imagePath,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'date_key': dateKey,
        'name': name,
        'meal_type': mealType.name,
        'serving_size': servingSize,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'health_tips': healthTips,
        'image_path': imagePath,
        'source': source.name,
        'is_favorite': isFavorite ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory MealEntry.fromMap(Map<String, Object?> map) {
    return MealEntry(
      id: map['id'] as String,
      dateKey: map['date_key'] as String,
      name: map['name'] as String,
      mealType: MealType.values.firstWhere(
        (e) => e.name == map['meal_type'],
        orElse: () => MealType.lunch,
      ),
      servingSize: (map['serving_size'] as String?) ?? '1 serving',
      calories: (map['calories'] as num).toDouble(),
      protein: (map['protein'] as num).toDouble(),
      carbs: (map['carbs'] as num).toDouble(),
      fat: (map['fat'] as num).toDouble(),
      healthTips: (map['health_tips'] as String?) ?? '',
      imagePath: map['image_path'] as String?,
      source: MealSource.values.firstWhere(
        (e) => e.name == map['source'],
        orElse: () => MealSource.manual,
      ),
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
