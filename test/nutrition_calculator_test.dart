import 'package:flutter_test/flutter_test.dart';
import 'package:kalee_ios_app/core/utils/nutrition_calculator.dart';
import 'package:kalee_ios_app/domain/entities/user_profile.dart';

void main() {
  test('Mifflin-St Jeor BMR and target calculations', () {
    const profile = UserProfile(
      name: 'Test',
      gender: Gender.male,
      age: 30,
      weightKg: 80,
      heightCm: 180,
      targetWeightKg: 75,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: HealthGoal.lose,
      waterGoalMl: 2500,
      hasCompletedOnboarding: true,
    );

    final bmr = NutritionCalculator.calculateBmr(
      gender: profile.gender,
      age: profile.age,
      weightKg: profile.weightKg,
      heightCm: profile.heightCm,
    );
    expect(bmr, closeTo(1780.0, 0.1));

    final targets = NutritionCalculator.calculateTargets(profile);
    expect(targets.calories, greaterThanOrEqualTo(1500));
    expect(targets.proteinGrams, greaterThan(0));
    expect(targets.carbsGrams, greaterThan(0));
    expect(targets.fatGrams, greaterThan(0));
  });

  test('Auto-calc calories formula P*4 + C*4 + F*9', () {
    final kcal = NutritionCalculator.caloriesFromMacros(
      proteinGrams: 150,
      carbsGrams: 200,
      fatGrams: 60,
    );
    expect(kcal, 1940);
  });
}
