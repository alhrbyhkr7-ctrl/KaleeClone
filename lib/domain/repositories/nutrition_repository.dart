import '../entities/daily_summary.dart';
import '../entities/meal_entry.dart';
import '../entities/nutrition_targets.dart';
import '../entities/user_profile.dart';

abstract interface class NutritionRepository {
  Future<(UserProfile, NutritionTargets)> loadProfileAndTargets();
  Future<void> saveProfileAndTargets(
    UserProfile profile,
    NutritionTargets targets,
  );
  Future<List<MealEntry>> getMealsForDate(String dateKey);
  Future<List<MealEntry>> getMealsInRange(String startKey, String endKey);
  Future<void> addMeal(MealEntry meal);
  Future<void> updateMeal(MealEntry meal);
  Future<void> deleteMeal(String id);
  Future<int> getWaterForDate(String dateKey);
  Future<void> setWaterForDate(String dateKey, int amountMl);
  Future<List<WeightLogEntry>> getWeightLogs();
  Future<void> addWeightLog(WeightLogEntry entry);
  Future<int> calculateStreak();
}
