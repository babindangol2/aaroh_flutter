enum MealType { breakfast, lunch, snack, dinner }

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.servingDescription,
    required this.calories,
    required this.proteinGrams,
    required this.nutritionVerified,
  });

  final int id;
  final String name;
  final String category;
  final String servingDescription;
  final double calories;
  final double proteinGrams;
  final bool nutritionVerified;
}

class MealItem {
  const MealItem({
    required this.id,
    required this.title,
    required this.type,
    required this.food,
    required this.instructions,
    required this.isCustom,
  });

  final int id;
  final String title;
  final MealType type;
  final FoodItem? food;
  final String? instructions;
  final bool isCustom;
}

class MealLog {
  const MealLog({
    required this.id,
    required this.meal,
    required this.loggedAt,
    required this.servings,
    required this.isConsumed,
  });

  final int id;
  final MealItem meal;
  final DateTime loggedAt;
  final double servings;
  final bool isConsumed;

  double get calories => (meal.food?.calories ?? 0) * servings;
  double get proteinGrams => (meal.food?.proteinGrams ?? 0) * servings;
}

extension MealTypeLabel on MealType {
  String get label => switch (this) {
    MealType.breakfast => 'Breakfast',
    MealType.lunch => 'Lunch',
    MealType.snack => 'Snack',
    MealType.dinner => 'Dinner',
  };
}
