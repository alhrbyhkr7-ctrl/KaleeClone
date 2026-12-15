import 'dart:typed_data';
import '../entities/ai_meal_analysis.dart';
import '../entities/meal_battle_result.dart';
import '../entities/user_profile.dart';

class AiAnalysisException implements Exception {
  const AiAnalysisException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AiAnalysisException($code): $message';
}

abstract interface class AiNutritionService {
  Future<AiMealAnalysis> analyzeMeal({
    required String apiKey,
    required String model,
    required String languageCode,
    Uint8List? imageBytes,
    String? imageMimeType,
    String? description,
  });

  Future<MealBattleResult> compareMeals({
    required String apiKey,
    required String model,
    required String languageCode,
    required String optionA,
    required String optionB,
    required HealthGoal goal,
    required int remainingCalories,
    required int remainingProtein,
    required int remainingCarbs,
    required int remainingFat,
  });
}
