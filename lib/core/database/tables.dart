import 'package:drift/drift.dart';

class UserProfiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get displayName => text().withDefault(const Constant(''))();
  IntColumn get age => integer().withDefault(const Constant(26))();
  RealColumn get currentWeightKg => real().withDefault(const Constant(70))();
  RealColumn get heightCm => real().withDefault(const Constant(158))();
  RealColumn get targetWeightKg => real().withDefault(const Constant(60))();
  TextColumn get dietaryPreference =>
      text().withDefault(const Constant('both'))();
  TextColumn get sex => text().nullable()();
  TextColumn get activityLevel => text().nullable()();
  DateTimeColumn get targetDate => dateTime().nullable()();
  BoolColumn get onboardingComplete =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class UserPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class WeightEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get loggedAt => dateTime()();
  RealColumn get weightKg => real()();
  RealColumn get waistCm => real().nullable()();
  TextColumn get note => text().nullable()();
}

class ProgressPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get capturedAt => dateTime()();
  TextColumn get privatePath => text()();
}

class RoutineActivities extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get activityType => text()();
  DateTimeColumn get startAt => dateTime()();
  IntColumn get durationMinutes => integer()();
  TextColumn get repeatDays => text().withDefault(const Constant(''))();
  BoolColumn get notificationEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get completionStatus =>
      text().withDefault(const Constant('pending'))();
}

class RoutineCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get activityId => integer().references(
    RoutineActivities,
    #id,
    onDelete: KeyAction.cascade,
  )();
  DateTimeColumn get scheduledDate => dateTime()();
  TextColumn get status => text()();
}

class RoutineActivityRepeatDays extends Table {
  IntColumn get activityId => integer().references(
    RoutineActivities,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get weekday => integer()();

  @override
  Set<Column<Object>> get primaryKey => {activityId, weekday};
}

class FoodItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get servingDescription => text()();
  RealColumn get calories => real()();
  RealColumn get proteinGrams => real()();
  BoolColumn get nutritionVerified =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isSeeded => boolean().withDefault(const Constant(true))();
}

class Meals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get mealType => text()();
  IntColumn get foodItemId => integer().nullable().references(FoodItems, #id)();
  TextColumn get instructions => text().nullable()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
}

class MealEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mealId => integer().references(Meals, #id)();
  DateTimeColumn get loggedAt => dateTime()();
  RealColumn get servings => real().withDefault(const Constant(1))();
  BoolColumn get isConsumed => boolean().withDefault(const Constant(true))();
}

class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get instructions => text()();
  IntColumn get durationMinutes => integer()();
  IntColumn get sets => integer().nullable()();
  IntColumn get repetitions => integer().nullable()();
  IntColumn get restSeconds => integer().withDefault(const Constant(30))();
  BoolColumn get isSeeded => boolean().withDefault(const Constant(true))();
}

class WorkoutPlans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get scheduledDays => text().withDefault(const Constant(''))();
  TextColumn get exerciseIds => text().withDefault(const Constant(''))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
}

class WorkoutPlanExercises extends Table {
  IntColumn get workoutPlanId =>
      integer().references(WorkoutPlans, #id, onDelete: KeyAction.cascade)();
  IntColumn get exerciseId =>
      integer().references(Exercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();

  @override
  Set<Column<Object>> get primaryKey => {workoutPlanId, exerciseId};
}

class WorkoutPlanDays extends Table {
  IntColumn get workoutPlanId =>
      integer().references(WorkoutPlans, #id, onDelete: KeyAction.cascade)();
  IntColumn get weekday => integer()();

  @override
  Set<Column<Object>> get primaryKey => {workoutPlanId, weekday};
}

class WorkoutSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutPlanId =>
      integer().nullable().references(WorkoutPlans, #id)();
  TextColumn get title => text()();
  DateTimeColumn get completedAt => dateTime()();
  IntColumn get durationMinutes => integer()();
  TextColumn get note => text().nullable()();
}

class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get unit => text().withDefault(const Constant(''))();
  RealColumn get dailyTarget => real().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class HabitCompletions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId => integer().references(Habits, #id)();
  DateTimeColumn get completedAt => dateTime()();
  RealColumn get amount => real().withDefault(const Constant(1))();
}

class NotificationSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get category => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(false))();
  TextColumn get timeOfDay => text().nullable()();
  IntColumn get quietStartMinutes => integer().nullable()();
  IntColumn get quietEndMinutes => integer().nullable()();
}
