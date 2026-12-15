import '../../domain/entities/nutrition_targets.dart';
import '../../domain/entities/user_profile.dart';
import '../constants/nutrition_constants.dart';

abstract final class NutritionCalculator {
  /// Mifflin-St Jeor BMR equation.
  static double calculateBmr({
    required Gender gender,
    required int age,
    required double weightKg,
    required double heightCm,
  }) {
    final base = (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age);
    return gender == Gender.male ? base + 5.0 : base - 161.0;
  }

  static double calculateTdee({
    required double bmr,
    required ActivityLevel activityLevel,
  }) {
    return bmr * activityLevel.multiplier;
  }

  static double calculateBmi({
    required double weightKg,
    required double heightCm,
  }) {
    final heightM = heightCm / 100.0;
    if (heightM <= 0) return 0;
    return weightKg / (heightM * heightM);
  }

  static NutritionTargets calculateTargets(UserProfile profile) {
    final bmr = calculateBmr(
      gender: profile.gender,
      age: profile.age,
      weightKg: profile.weightKg,
      heightCm: profile.heightCm,
    );
    final tdee = calculateTdee(
      bmr: bmr,
      activityLevel: profile.activityLevel,
    );

    final delta = switch (profile.goal) {
      HealthGoal.lose => -500.0,
      HealthGoal.maintain => 0.0,
      HealthGoal.gain => 350.0,
    };

    final minSafe = profile.gender == Gender.male
        ? NutritionConstants.minSafeCaloriesMale
        : NutritionConstants.minSafeCaloriesFemale;

    final targetCalories = (tdee + delta).round().clamp(minSafe, 5000);

    // Macro split: 30% Protein, 40% Carbs, 30% Fat (adjustable in Settings/Onboarding)
    final proteinGrams =
        ((targetCalories * 0.30) / NutritionConstants.kcalPerProteinGram)
            .round();
    final carbsGrams =
        ((targetCalories * 0.40) / NutritionConstants.kcalPerCarbsGram).round();
    final fatGrams =
        ((targetCalories * 0.30) / NutritionConstants.kcalPerFatGram).round();

    return NutritionTargets(
      calories: targetCalories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
    );
  }

  static int caloriesFromMacros({
    required int proteinGrams,
    required int carbsGrams,
    required int fatGrams,
  }) {
    return ((proteinGrams * NutritionConstants.kcalPerProteinGram) +
            (carbsGrams * NutritionConstants.kcalPerCarbsGram) +
            (fatGrams * NutritionConstants.kcalPerFatGram))
        .round();
  }
}
