abstract final class NutritionConstants {
  static const double kcalPerProteinGram = 4.0;
  static const double kcalPerCarbsGram = 4.0;
  static const double kcalPerFatGram = 9.0;

  static const int minSafeCaloriesFemale = 1200;
  static const int minSafeCaloriesMale = 1500;

  static const int defaultWaterGoalMl = 2500;
  static const int waterStepMl = 250;

  static const String defaultGeminiModel = 'gemini-2.5-flash';
  static const List<String> availableGeminiModels = [
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-2.5-pro',
  ];
}
