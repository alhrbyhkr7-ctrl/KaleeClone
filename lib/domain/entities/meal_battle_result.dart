class MealBattleOptionStats {
  const MealBattleOptionStats({
    required this.name,
    required this.servingSize,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.fiber,
    required this.satietyScore,
  });

  final String name;
  final String servingSize;
  final double calories;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;
  final int satietyScore;

  factory MealBattleOptionStats.fromJson(Map<String, dynamic> json) {
    return MealBattleOptionStats(
      name: (json['name'] ?? '').toString(),
      servingSize: (json['serving_size'] ?? '1 serving').toString(),
      calories: _toDouble(json['kcal'] ?? json['calories']),
      protein: _toDouble(json['protein'] ?? json['protein_g']),
      carbs: _toDouble(json['carbs'] ?? json['carbs_g']),
      fats: _toDouble(json['fats'] ?? json['fat'] ?? json['fats_g']),
      fiber: _toDouble(json['fiber'] ?? json['fiber_g']),
      satietyScore:
          _toDouble(json['satiety_score'], fallback: 5).round().clamp(1, 10),
    );
  }

  static double _toDouble(Object? value, {double fallback = 0.0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }
}

class MealBattleResult {
  const MealBattleResult({
    required this.optionA,
    required this.optionB,
    required this.winner,
    required this.verdictBadge,
    required this.verdictReason,
    required this.losingOptionTip,
  });

  final MealBattleOptionStats optionA;
  final MealBattleOptionStats optionB;
  final String winner; // 'A' or 'B'
  final String verdictBadge;
  final String verdictReason;
  final String losingOptionTip;

  MealBattleOptionStats get winningOption => winner == 'B' ? optionB : optionA;

  factory MealBattleResult.fromJson(Map<String, dynamic> json) {
    final rawWinner = (json['winner'] ?? 'A').toString().trim().toUpperCase();
    return MealBattleResult(
      optionA: MealBattleOptionStats.fromJson(
        (json['option_a'] as Map<String, dynamic>?) ?? const {},
      ),
      optionB: MealBattleOptionStats.fromJson(
        (json['option_b'] as Map<String, dynamic>?) ?? const {},
      ),
      winner: rawWinner == 'B' ? 'B' : 'A',
      verdictBadge: (json['verdict_badge'] ?? '').toString(),
      verdictReason: (json['verdict_reason'] ?? '').toString(),
      losingOptionTip: (json['losing_option_tip'] ?? '').toString(),
    );
  }
}
