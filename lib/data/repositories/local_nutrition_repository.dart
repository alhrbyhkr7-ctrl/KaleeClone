import 'package:sqflite/sqflite.dart';
import '../../core/utils/date_formatter.dart';
import '../../domain/entities/daily_summary.dart';
import '../../domain/entities/meal_entry.dart';
import '../../domain/entities/nutrition_targets.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/nutrition_repository.dart';
import '../local/app_database.dart';

class LocalNutritionRepository implements NutritionRepository {
  LocalNutritionRepository({AppDatabase? database})
      : _dbProvider = database ?? AppDatabase.instance;

  final AppDatabase _dbProvider;

  @override
  Future<(UserProfile, NutritionTargets)> loadProfileAndTargets() async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'user_profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (rows.isEmpty) {
      return (UserProfile.initial(), NutritionTargets.defaultTargets());
    }

    final row = rows.first;
    final profile = UserProfile(
      name: (row['name'] as String?) ?? '',
      gender: Gender.values.firstWhere(
        (g) => g.name == row['gender'],
        orElse: () => Gender.male,
      ),
      age: (row['age'] as int?) ?? 26,
      weightKg: (row['weight_kg'] as num?)?.toDouble() ?? 75.0,
      heightCm: (row['height_cm'] as num?)?.toDouble() ?? 175.0,
      targetWeightKg: (row['target_weight_kg'] as num?)?.toDouble() ?? 70.0,
      activityLevel: ActivityLevel.values.firstWhere(
        (a) => a.name == row['activity_level'],
        orElse: () => ActivityLevel.moderatelyActive,
      ),
      goal: HealthGoal.values.firstWhere(
        (g) => g.name == row['goal'],
        orElse: () => HealthGoal.lose,
      ),
      waterGoalMl: (row['water_goal_ml'] as int?) ?? 2500,
      hasCompletedOnboarding:
          ((row['has_completed_onboarding'] as int?) ?? 0) == 1,
    );

    final targets = NutritionTargets(
      calories: (row['calorie_target'] as int?) ?? 2000,
      proteinGrams: (row['protein_target'] as int?) ?? 150,
      carbsGrams: (row['carbs_target'] as int?) ?? 200,
      fatGrams: (row['fat_target'] as int?) ?? 67,
    );

    return (profile, targets);
  }

  @override
  Future<void> saveProfileAndTargets(
    UserProfile profile,
    NutritionTargets targets,
  ) async {
    final db = await _dbProvider.database;
    await db.insert(
      'user_profile',
      {
        'id': 1,
        'name': profile.name,
        'gender': profile.gender.name,
        'age': profile.age,
        'weight_kg': profile.weightKg,
        'height_cm': profile.heightCm,
        'target_weight_kg': profile.targetWeightKg,
        'activity_level': profile.activityLevel.name,
        'goal': profile.goal.name,
        'calorie_target': targets.calories,
        'protein_target': targets.proteinGrams,
        'carbs_target': targets.carbsGrams,
        'fat_target': targets.fatGrams,
        'water_goal_ml': profile.waterGoalMl,
        'has_completed_onboarding': profile.hasCompletedOnboarding ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<MealEntry>> getMealsForDate(String dateKey) async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'meals',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'created_at DESC',
    );
    return rows.map(MealEntry.fromMap).toList();
  }

  @override
  Future<List<MealEntry>> getMealsInRange(
    String startKey,
    String endKey,
  ) async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'meals',
      where: 'date_key >= ? AND date_key <= ?',
      whereArgs: [startKey, endKey],
      orderBy: 'date_key DESC, created_at DESC',
    );
    return rows.map(MealEntry.fromMap).toList();
  }

  @override
  Future<void> addMeal(MealEntry meal) async {
    final db = await _dbProvider.database;
    await db.insert(
      'meals',
      meal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateMeal(MealEntry meal) async {
    final db = await _dbProvider.database;
    await db.update(
      'meals',
      meal.toMap(),
      where: 'id = ?',
      whereArgs: [meal.id],
    );
  }

  @override
  Future<void> deleteMeal(String id) async {
    final db = await _dbProvider.database;
    await db.delete('meals', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> getWaterForDate(String dateKey) async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'water_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['amount_ml'] as int?) ?? 0;
  }

  @override
  Future<void> setWaterForDate(String dateKey, int amountMl) async {
    final db = await _dbProvider.database;
    final clamped = amountMl < 0 ? 0 : amountMl;
    await db.insert(
      'water_logs',
      {'date_key': dateKey, 'amount_ml': clamped},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<WeightLogEntry>> getWeightLogs() async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'weight_logs',
      orderBy: 'date_key ASC, created_at ASC',
    );
    return rows.map(WeightLogEntry.fromMap).toList();
  }

  @override
  Future<void> addWeightLog(WeightLogEntry entry) async {
    final db = await _dbProvider.database;
    await db.insert(
      'weight_logs',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<int> calculateStreak() async {
    final db = await _dbProvider.database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT date_key FROM meals ORDER BY date_key DESC',
    );
    if (rows.isEmpty) return 0;

    final loggedKeys = rows.map((r) => r['date_key'] as String).toSet();
    final today = DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);

    // If nothing logged today yet, check starting from yesterday
    if (!loggedKeys.contains(DateFormatter.toKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!loggedKeys.contains(DateFormatter.toKey(cursor))) {
        return 0;
      }
    }

    var streak = 0;
    while (loggedKeys.contains(DateFormatter.toKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
