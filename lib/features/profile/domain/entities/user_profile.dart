enum DietaryPreference { vegetarian, nonVegetarian, both }

enum Sex { female, male, preferNotToSay }

enum ActivityLevel { sedentary, lightlyActive, moderatelyActive, veryActive }

class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.age,
    required this.currentWeightKg,
    required this.heightCm,
    required this.targetWeightKg,
    required this.dietaryPreference,
    this.isOnboardingComplete = false,
    this.sex,
    this.activityLevel,
    this.targetDate,
  });

  factory UserProfile.startingDefaults() => const UserProfile(
    displayName: '',
    age: 26,
    currentWeightKg: 70,
    heightCm: 158,
    targetWeightKg: 60,
    dietaryPreference: DietaryPreference.both,
  );

  final String displayName;
  final int age;
  final double currentWeightKg;
  final double heightCm;
  final double targetWeightKg;
  final DietaryPreference dietaryPreference;
  final bool isOnboardingComplete;
  final Sex? sex;
  final ActivityLevel? activityLevel;
  final DateTime? targetDate;
}

extension DietaryPreferenceLabel on DietaryPreference {
  String get label => switch (this) {
    DietaryPreference.vegetarian => 'Vegetarian',
    DietaryPreference.nonVegetarian => 'Non-vegetarian',
    DietaryPreference.both => 'Both',
  };
}

extension SexLabel on Sex {
  String get label => switch (this) {
    Sex.female => 'Female',
    Sex.male => 'Male',
    Sex.preferNotToSay => 'Prefer not to say',
  };
}

extension ActivityLevelLabel on ActivityLevel {
  String get label => switch (this) {
    ActivityLevel.sedentary => 'Mostly sitting',
    ActivityLevel.lightlyActive => 'Lightly active',
    ActivityLevel.moderatelyActive => 'Moderately active',
    ActivityLevel.veryActive => 'Very active',
  };
}
