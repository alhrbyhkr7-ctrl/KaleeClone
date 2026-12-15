class AiMealAnalysis {
  const AiMealAnalysis({
    required this.foodName,
    required this.servingSize,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.healthTips,
    this.confidence = 0.85,
  });

  final String foodName;
  final String servingSize;
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final String healthTips;
  final double confidence;

  factory AiMealAnalysis.fromJson(Map<String, dynamic> json) {
    return AiMealAnalysis(
      foodName: (json['food_name'] ?? json['foodName'] ?? 'Meal').toString(),
      servingSize:
          (json['serving_size'] ?? json['servingSize'] ?? '1 serving')
              .toString(),
      calories: _toDouble(json['calories']),
      proteinGrams: _toDouble(json['protein_g'] ?? json['protein']),
      carbsGrams: _toDouble(json['carbs_g'] ?? json['carbs']),
      fatsGrams: _toDouble(json['fats_g'] ?? json['fat'] ?? json['fats']),
      healthTips:
          (json['health_tips'] ?? json['healthTips'] ?? '').toString(),
      confidence: _toDouble(json['confidence'], fallback: 0.85).clamp(0.0, 1.0),
    );
  }

  static double _toDouble(Object? value, {double fallback = 0.0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }
}
