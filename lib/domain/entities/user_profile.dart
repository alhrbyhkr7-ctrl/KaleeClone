enum Gender { male, female }

enum ActivityLevel {
  sedentary(1.2),
  lightlyActive(1.375),
  moderatelyActive(1.55),
  veryActive(1.725),
  extremelyActive(1.9);

  const ActivityLevel(this.multiplier);
  final double multiplier;
}

enum HealthGoal { lose, maintain, gain }

class UserProfile {
  const UserProfile({
    required this.name,
    required this.gender,
    required this.age,
    required this.weightKg,
    required this.heightCm,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goal,
    required this.waterGoalMl,
    required this.hasCompletedOnboarding,
  });

  final String name;
  final Gender gender;
  final int age;
  final double weightKg;
  final double heightCm;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final HealthGoal goal;
  final int waterGoalMl;
  final bool hasCompletedOnboarding;

  factory UserProfile.initial() => const UserProfile(
        name: '',
        gender: Gender.male,
        age: 26,
        weightKg: 75.0,
        heightCm: 175.0,
        targetWeightKg: 70.0,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: HealthGoal.lose,
        waterGoalMl: 2500,
        hasCompletedOnboarding: false,
      );

  UserProfile copyWith({
    String? name,
    Gender? gender,
    int? age,
    double? weightKg,
    double? heightCm,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    HealthGoal? goal,
    int? waterGoalMl,
    bool? hasCompletedOnboarding,
  }) {
    return UserProfile(
      name: name ?? this.name,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      goal: goal ?? this.goal,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }
}
