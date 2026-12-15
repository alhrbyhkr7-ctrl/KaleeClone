import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/constants/nutrition_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/nutrition_calculator.dart';
import '../../data/local/preferences_store.dart';
import '../../data/remote/gemini_nutrition_service.dart';
import '../../data/repositories/local_nutrition_repository.dart';
import '../../domain/entities/ai_meal_analysis.dart';
import '../../domain/entities/daily_summary.dart';
import '../../domain/entities/meal_battle_result.dart';
import '../../domain/entities/meal_entry.dart';
import '../../domain/entities/nutrition_targets.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/ai_nutrition_service.dart';
import '../../domain/repositories/nutrition_repository.dart';

class AppController extends ChangeNotifier {
  AppController({
    NutritionRepository? repository,
    AiNutritionService? aiService,
    PreferencesStore? preferences,
  })  : _repository = repository ?? LocalNutritionRepository(),
        _aiService = aiService ?? GeminiNutritionService(),
        _preferences = preferences ?? PreferencesStore();

  final NutritionRepository _repository;
  final AiNutritionService _aiService;
  final PreferencesStore _preferences;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  UserProfile _profile = UserProfile.initial();
  UserProfile get profile => _profile;

  NutritionTargets _targets = NutritionTargets.defaultTargets();
  NutritionTargets get targets => _targets;

  DateTime _selectedDate = DateTime.now();
  DateTime get selectedDate => _selectedDate;
  String get selectedDateKey => DateFormatter.toKey(_selectedDate);

  List<MealEntry> _selectedDayMeals = const [];
  List<MealEntry> get selectedDayMeals => _selectedDayMeals;

  int _selectedDayWaterMl = 0;
  int get selectedDayWaterMl => _selectedDayWaterMl;

  int _streakDays = 0;
  int get streakDays => _streakDays;

  List<WeightLogEntry> _weightLogs = const [];
  List<WeightLogEntry> get weightLogs => _weightLogs;

  List<MealEntry> _historyMeals = const [];
  List<MealEntry> get historyMeals => _historyMeals;

  String _localeCode = 'ar';
  String get localeCode => _localeCode;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  String _geminiApiKey = '';
  String get geminiApiKey => _geminiApiKey;
  bool get hasGeminiKey => _geminiApiKey.trim().isNotEmpty;

  String _geminiModel = NutritionConstants.defaultGeminiModel;
  String get geminiModel => _geminiModel;

  DailySummary get selectedDaySummary => DailySummary(
        dateKey: selectedDateKey,
        meals: _selectedDayMeals,
        waterMl: _selectedDayWaterMl,
      );

  int get remainingCalories =>
      (_targets.calories - selectedDaySummary.totalCalories.round())
          .clamp(0, 10000);

  int get remainingProtein =>
      (_targets.proteinGrams - selectedDaySummary.totalProtein.round())
          .clamp(0, 1000);

  int get remainingCarbs =>
      (_targets.carbsGrams - selectedDaySummary.totalCarbs.round())
          .clamp(0, 1000);

  int get remainingFat =>
      (_targets.fatGrams - selectedDaySummary.totalFat.round()).clamp(0, 1000);

  Future<void> initialize() async {
    _localeCode = await _preferences.getLocaleCode();
    _themeMode = await _preferences.getThemeMode();
    _geminiApiKey = await _preferences.getGeminiApiKey();
    _geminiModel = await _preferences.getGeminiModel();

    final loaded = await _repository.loadProfileAndTargets();
    _profile = loaded.$1;
    _targets = loaded.$2;

    await _refreshSelectedDay();
    _weightLogs = await _repository.getWeightLogs();
    await loadHistoryRange(days: 30);

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _refreshSelectedDay() async {
    final key = selectedDateKey;
    _selectedDayMeals = await _repository.getMealsForDate(key);
    _selectedDayWaterMl = await _repository.getWaterForDate(key);
    _streakDays = await _repository.calculateStreak();
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = DateTime(date.year, date.month, date.day);
    await _refreshSelectedDay();
    notifyListeners();
  }

  Future<void> completeOnboarding(
    UserProfile newProfile,
    NutritionTargets customTargets,
  ) async {
    _profile = newProfile.copyWith(hasCompletedOnboarding: true);
    _targets = customTargets;
    await _repository.saveProfileAndTargets(_profile, _targets);

    final todayKey = DateFormatter.toKey(DateTime.now());
    final initialWeight = WeightLogEntry(
      id: 'w_${DateTime.now().millisecondsSinceEpoch}',
      dateKey: todayKey,
      weightKg: _profile.weightKg,
      createdAt: DateTime.now(),
    );
    await _repository.addWeightLog(initialWeight);
    _weightLogs = await _repository.getWeightLogs();
    notifyListeners();
  }

  Future<void> addMeal(MealEntry meal) async {
    await _repository.addMeal(meal);
    await _refreshSelectedDay();
    await loadHistoryRange(days: 30);
    notifyListeners();
  }

  Future<void> logMeal(MealEntry meal) => addMeal(meal);

  Future<void> deleteMeal(String id) async {
    await _repository.deleteMeal(id);
    await _refreshSelectedDay();
    await loadHistoryRange(days: 30);
    notifyListeners();
  }

  Future<void> toggleFavorite(MealEntry meal) async {
    final updated = meal.copyWith(isFavorite: !meal.isFavorite);
    await _repository.updateMeal(updated);
    await _refreshSelectedDay();
    notifyListeners();
  }

  Future<void> adjustWater(int deltaMl) async {
    final next = (_selectedDayWaterMl + deltaMl).clamp(0, 10000);
    _selectedDayWaterMl = next;
    await _repository.setWaterForDate(selectedDateKey, next);
    notifyListeners();
  }

  Future<void> logWeight(double weightKg) async {
    final now = DateTime.now();
    final entry = WeightLogEntry(
      id: 'w_${now.millisecondsSinceEpoch}',
      dateKey: DateFormatter.toKey(now),
      weightKg: weightKg,
      createdAt: now,
    );
    await _repository.addWeightLog(entry);
    _profile = _profile.copyWith(weightKg: weightKg);
    await _repository.saveProfileAndTargets(_profile, _targets);
    _weightLogs = await _repository.getWeightLogs();
    notifyListeners();
  }

  Future<void> loadHistoryRange({int days = 30}) async {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    final start = end.subtract(Duration(days: days - 1));
    _historyMeals = await _repository.getMealsInRange(
      DateFormatter.toKey(start),
      DateFormatter.toKey(end),
    );
  }

  Future<AiMealAnalysis> analyzeMealWithAi({
    Uint8List? imageBytes,
    String? imageMimeType,
    String? description,
  }) {
    return _aiService.analyzeMeal(
      apiKey: _geminiApiKey,
      model: _geminiModel,
      languageCode: _localeCode,
      imageBytes: imageBytes,
      imageMimeType: imageMimeType,
      description: description,
    );
  }

  Future<MealBattleResult> compareMealsInBattle({
    required String optionA,
    required String optionB,
  }) {
    return _aiService.compareMeals(
      apiKey: _geminiApiKey,
      model: _geminiModel,
      languageCode: _localeCode,
      optionA: optionA,
      optionB: optionB,
      goal: _profile.goal,
      remainingCalories: remainingCalories,
      remainingProtein: remainingProtein,
      remainingCarbs: remainingCarbs,
      remainingFat: remainingFat,
    );
  }

  Future<void> setLocale(String code) async {
    _localeCode = code;
    await _preferences.setLocaleCode(code);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _preferences.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> saveGeminiApiKey(String key) async {
    _geminiApiKey = key.trim();
    await _preferences.setGeminiApiKey(_geminiApiKey);
    notifyListeners();
  }

  Future<void> setGeminiModel(String model) async {
    _geminiModel = model;
    await _preferences.setGeminiModel(model);
    notifyListeners();
  }

  Future<void> updateTargets(NutritionTargets newTargets) async {
    _targets = newTargets;
    await _repository.saveProfileAndTargets(_profile, _targets);
    notifyListeners();
  }

  Future<void> updateProfileAndRecalculate(UserProfile updatedProfile) async {
    _profile = updatedProfile;
    _targets = NutritionCalculator.calculateTargets(updatedProfile);
    await _repository.saveProfileAndTargets(_profile, _targets);
    notifyListeners();
  }

  Future<void> updateWaterGoal(int goalMl) async {
    _profile = _profile.copyWith(waterGoalMl: goalMl.clamp(500, 8000));
    await _repository.saveProfileAndTargets(_profile, _targets);
    notifyListeners();
  }
}
