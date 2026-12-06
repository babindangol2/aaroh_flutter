import 'package:drift/drift.dart';

import 'dart:io';

import '../../features/meals/domain/meal_item.dart' as domain;
import '../../features/notifications/domain/reminder_setting.dart';
import '../../features/profile/domain/entities/user_profile.dart' as domain;
import '../../features/progress/domain/progress_photo.dart';
import '../../features/progress/domain/weight_entry.dart';
import '../../features/routine/domain/routine_activity.dart' as domain;
import '../../features/routine/domain/habit.dart' as domain;
import '../../features/workouts/domain/exercise.dart' as domain;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/fit_track_database.dart'
    hide ProgressPhoto, UserProfile, WeightEntry;

abstract interface class FitnessRepository {
  Future<domain.UserProfile> loadProfile();
  Future<void> saveProfile(domain.UserProfile profile);
  Future<String?> loadThemePreference();
  Future<void> saveThemePreference(String themeMode);
  Future<List<domain.RoutineActivity>> loadRoutine(DateTime date);
  Future<List<domain.RoutineActivity>> loadAllRoutineActivities();
  Future<void> saveRoutine({
    int? id,
    required String title,
    required domain.RoutineType type,
    required DateTime startAt,
    required int durationMinutes,
    required Set<int> repeatDays,
    required bool notificationEnabled,
  });
  Future<void> setRoutineStatus(
    int id,
    DateTime date,
    domain.ActivityStatus status,
  );
  Future<void> deleteRoutine(int id);
  Future<List<domain.Habit>> loadHabits(DateTime date);
  Future<void> setHabitCompletion(int habitId, DateTime date, bool completed);
  Future<List<domain.MealItem>> loadMeals();
  Future<List<domain.MealLog>> loadMealLogs(DateTime date);
  Future<List<domain.FoodItem>> loadFoods();
  Future<void> logMeal(int mealId, DateTime date, double servings);
  Future<void> markMealConsumed(int entryId, bool consumed);
  Future<void> updateMealServings(int entryId, double servings);
  Future<void> addCustomMeal({
    required String title,
    required domain.MealType type,
    required String servingDescription,
    required double calories,
    required double proteinGrams,
  });
  Future<List<domain.Exercise>> loadExercises();
  Future<List<domain.WorkoutSession>> loadWorkoutSessions();
  Future<List<domain.WorkoutPlan>> loadWorkoutPlans();
  Future<void> saveWorkoutPlan({
    int? id,
    required String title,
    required List<int> exerciseIds,
    required Set<int> scheduledDays,
  });
  Future<void> logWorkout(String title, int durationMinutes, {int? planId});
  Future<void> addCustomExercise({
    required String name,
    required String instructions,
    required int durationMinutes,
  });
  Future<List<WeightEntry>> loadWeightEntries();
  Future<void> addWeightEntry({
    required DateTime date,
    required double weightKg,
    double? waistCm,
    String? note,
  });
  Future<List<ProgressPhoto>> loadProgressPhotos();
  Future<void> addProgressPhoto(List<int> bytes, DateTime date);
  Future<void> deleteProgressPhoto(ProgressPhoto photo);
  Future<Map<String, ReminderSetting>> loadNotificationSettings();
  Future<void> saveNotificationSetting(ReminderSetting setting);
  Future<QuietHours> loadQuietHours();
  Future<void> saveQuietHours(QuietHours quietHours);
}

class DriftFitnessRepository implements FitnessRepository {
  DriftFitnessRepository(this._database);

  final FitTrackDatabase _database;

  Future<void> initialize() async {
    final profile = await (_database.select(
      _database.userProfiles,
    )..where((row) => row.id.equals(1))).getSingleOrNull();
    if (profile == null) {
      await _database
          .into(_database.userProfiles)
          .insert(UserProfilesCompanion.insert(id: const Value(1)));
    }
    await _migrateLegacyJoinData();
    if (await _database
        .select(_database.foodItems)
        .get()
        .then((rows) => rows.isEmpty)) {
      await _seedMeals();
    }
    if (await _database
        .select(_database.exercises)
        .get()
        .then((rows) => rows.isEmpty)) {
      await _seedExercises();
    }
    if (await _database
        .select(_database.habits)
        .get()
        .then((rows) => rows.isEmpty)) {
      await _database.batch((batch) {
        batch.insertAll(_database.habits, [
          HabitsCompanion.insert(title: 'Morning walk', unit: Value('minutes')),
          HabitsCompanion.insert(title: 'Drink water', unit: Value('glasses')),
          HabitsCompanion.insert(title: 'Stretch', unit: Value('minutes')),
        ]);
      });
    }
    await _seedDefaultRoutineSchedule();
    await _migrateLegacyJoinData();
  }

  Future<void> _seedDefaultRoutineSchedule() async {
    const preferenceKey = 'routine_schedule_template_v2';
    final seedMarker = await (_database.select(
      _database.userPreferences,
    )..where((row) => row.key.equals(preferenceKey))).getSingleOrNull();
    if (seedMarker != null) return;

    final existing = await _database.select(_database.routineActivities).get();
    final legacyDefaults = existing.where(_isUnmodifiedLegacyRoutine).toList();
    final legacyIds = legacyDefaults.map((activity) => activity.id).toSet();
    final existingByKey = <String, List<RoutineActivity>>{};
    for (final activity in existing) {
      if (legacyIds.contains(activity.id)) continue;
      existingByKey
          .putIfAbsent(_routineSeedKey(activity), () => [])
          .add(activity);
    }
    final now = DateTime.now();
    final weekdays = {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    };
    final allDays = {...weekdays, DateTime.saturday, DateTime.sunday};
    const schedule =
        <
          ({
            String title,
            String type,
            int hour,
            int minute,
            int durationMinutes,
          })
        >[
          (
            title: 'Wake up, drink water',
            type: 'hydration',
            hour: 6,
            minute: 15,
            durationMinutes: 15,
          ),
          (
            title: 'Brisk walking',
            type: 'exercise',
            hour: 6,
            minute: 30,
            durationMinutes: 45,
          ),
          (
            title: 'Home workout / stretching',
            type: 'exercise',
            hour: 7,
            minute: 15,
            durationMinutes: 20,
          ),
          (
            title: 'Shower',
            type: 'custom',
            hour: 7,
            minute: 35,
            durationMinutes: 25,
          ),
          (
            title: 'Healthy breakfast',
            type: 'meal',
            hour: 8,
            minute: 0,
            durationMinutes: 30,
          ),
          (
            title: 'Get ready and commute',
            type: 'custom',
            hour: 8,
            minute: 30,
            durationMinutes: 60,
          ),
          (
            title: 'Office work',
            type: 'office',
            hour: 10,
            minute: 0,
            durationMinutes: 120,
          ),
          (
            title: 'FastAPI learning',
            type: 'learning',
            hour: 12,
            minute: 0,
            durationMinutes: 30,
          ),
          (
            title: 'Lunch',
            type: 'meal',
            hour: 12,
            minute: 30,
            durationMinutes: 45,
          ),
          (
            title: 'Office work',
            type: 'office',
            hour: 13,
            minute: 15,
            durationMinutes: 105,
          ),
          (
            title: 'FastAPI practice',
            type: 'learning',
            hour: 15,
            minute: 0,
            durationMinutes: 20,
          ),
          (
            title: 'Office work',
            type: 'office',
            hour: 15,
            minute: 20,
            durationMinutes: 100,
          ),
          (
            title: 'Return home / relax',
            type: 'custom',
            hour: 17,
            minute: 0,
            durationMinutes: 45,
          ),
          (
            title: 'Light walk',
            type: 'exercise',
            hour: 17,
            minute: 45,
            durationMinutes: 30,
          ),
          (
            title: 'FastAPI hands-on project',
            type: 'learning',
            hour: 18,
            minute: 15,
            durationMinutes: 60,
          ),
          (
            title: 'Dinner',
            type: 'meal',
            hour: 19,
            minute: 15,
            durationMinutes: 45,
          ),
          (
            title: 'Personal time',
            type: 'custom',
            hour: 20,
            minute: 0,
            durationMinutes: 60,
          ),
          (
            title: 'Review learning, prepare tomorrow',
            type: 'learning',
            hour: 21,
            minute: 0,
            durationMinutes: 30,
          ),
          (
            title: 'Sleep',
            type: 'sleep',
            hour: 22,
            minute: 0,
            durationMinutes: 495,
          ),
        ];

    await _database.transaction(() async {
      for (final activity in legacyDefaults) {
        await (_database.delete(
          _database.routineActivities,
        )..where((row) => row.id.equals(activity.id))).go();
      }

      for (final item in schedule) {
        final at = DateTime(
          now.year,
          now.month,
          now.day,
          item.hour,
          item.minute,
        );
        final matchingRoutines =
            existingByKey[_routineSeedKeyFromValues(
              title: item.title,
              startAt: at,
            )];
        if (matchingRoutines != null) {
          for (final activity in matchingRoutines) {
            final linkedDays = await (_database.select(
              _database.routineActivityRepeatDays,
            )..where((row) => row.activityId.equals(activity.id))).get();
            final currentDays = linkedDays.map((link) => link.weekday).toSet();
            if (currentDays.length == weekdays.length &&
                currentDays.containsAll(weekdays)) {
              await (_database.delete(
                _database.routineActivityRepeatDays,
              )..where((row) => row.activityId.equals(activity.id))).go();
              await _database.batch((batch) {
                batch.insertAll(
                  _database.routineActivityRepeatDays,
                  allDays
                      .map(
                        (weekday) => RoutineActivityRepeatDaysCompanion.insert(
                          activityId: activity.id,
                          weekday: weekday,
                        ),
                      )
                      .toList(),
                );
              });
            }
          }
          continue;
        }
        final activityId = await _database
            .into(_database.routineActivities)
            .insert(
              RoutineActivitiesCompanion.insert(
                title: item.title,
                activityType: item.type,
                startAt: at,
                durationMinutes: item.durationMinutes,
                repeatDays: const Value(''),
              ),
            );
        await _database.batch((batch) {
          batch.insertAll(
            _database.routineActivityRepeatDays,
            allDays
                .map(
                  (weekday) => RoutineActivityRepeatDaysCompanion.insert(
                    activityId: activityId,
                    weekday: weekday,
                  ),
                )
                .toList(),
          );
        });
      }

      await _database
          .into(_database.userPreferences)
          .insertOnConflictUpdate(
            UserPreferencesCompanion.insert(
              key: preferenceKey,
              value: 'seeded',
            ),
          );
    });
  }

  bool _isUnmodifiedLegacyRoutine(RoutineActivity activity) =>
      (activity.title == 'Morning walk' &&
          activity.activityType == 'exercise' &&
          activity.startAt.hour == 6 &&
          activity.startAt.minute == 30 &&
          activity.durationMinutes == 30 &&
          activity.repeatDays == '1,2,3,4,5,6,7' &&
          !activity.notificationEnabled) ||
      (activity.title == 'Office' &&
          activity.activityType == 'office' &&
          activity.startAt.hour == 10 &&
          activity.startAt.minute == 0 &&
          activity.durationMinutes == 420 &&
          activity.repeatDays == '1,2,3,4,5' &&
          !activity.notificationEnabled) ||
      (activity.title == 'FastAPI study' &&
          activity.activityType == 'learning' &&
          activity.startAt.hour == 17 &&
          activity.startAt.minute == 30 &&
          activity.durationMinutes == 45 &&
          activity.repeatDays == '1,2,3,4,5' &&
          !activity.notificationEnabled);

  String _routineSeedKey(RoutineActivity activity) => _routineSeedKeyFromValues(
    title: activity.title,
    startAt: activity.startAt,
  );

  String _routineSeedKeyFromValues({
    required String title,
    required DateTime startAt,
  }) => '${title.toLowerCase()}|${startAt.hour}:${startAt.minute}';

  Future<void> _migrateLegacyJoinData() async {
    final activities = await _database
        .select(_database.routineActivities)
        .get();
    for (final activity in activities) {
      final linkedDays = await (_database.select(
        _database.routineActivityRepeatDays,
      )..where((row) => row.activityId.equals(activity.id))).get();
      if (linkedDays.isEmpty && activity.repeatDays.isNotEmpty) {
        await _database.batch((batch) {
          batch.insertAll(
            _database.routineActivityRepeatDays,
            _parseDays(activity.repeatDays)
                .map(
                  (weekday) => RoutineActivityRepeatDaysCompanion.insert(
                    activityId: activity.id,
                    weekday: weekday,
                  ),
                )
                .toList(),
          );
        });
      }
    }

    final plans = await _database.select(_database.workoutPlans).get();
    for (final plan in plans) {
      final linkedExercises = await (_database.select(
        _database.workoutPlanExercises,
      )..where((row) => row.workoutPlanId.equals(plan.id))).get();
      if (linkedExercises.isEmpty && plan.exerciseIds.isNotEmpty) {
        final exerciseIds = plan.exerciseIds
            .split(',')
            .where((id) => id.isNotEmpty)
            .map(int.parse)
            .toList();
        await _database.batch((batch) {
          batch.insertAll(_database.workoutPlanExercises, [
            for (var index = 0; index < exerciseIds.length; index++)
              WorkoutPlanExercisesCompanion.insert(
                workoutPlanId: plan.id,
                exerciseId: exerciseIds[index],
                position: index,
              ),
          ]);
        });
      }
      final linkedDays = await (_database.select(
        _database.workoutPlanDays,
      )..where((row) => row.workoutPlanId.equals(plan.id))).get();
      if (linkedDays.isEmpty && plan.scheduledDays.isNotEmpty) {
        await _database.batch((batch) {
          batch.insertAll(
            _database.workoutPlanDays,
            _parseDays(plan.scheduledDays)
                .map(
                  (weekday) => WorkoutPlanDaysCompanion.insert(
                    workoutPlanId: plan.id,
                    weekday: weekday,
                  ),
                )
                .toList(),
          );
        });
      }
    }
  }

  Future<void> _seedMeals() async {
    final seedFoods = <FoodItemsCompanion>[
      _food('Dal bhat tarkari', 'Nepali meal', '1 plate', 560, 20),
      _food('Vegetable tarkari', 'Vegetarian', '1 cup', 140, 4),
      _food('Saag', 'Vegetarian', '1 cup', 90, 5),
      _food('Roti', 'Grain', '1 piece', 120, 4),
      _food('Chiura', 'Grain', '1 cup', 200, 4),
      _food('Boiled egg', 'Protein', '1 egg', 78, 6),
      _food('Chicken curry', 'Protein', '1 serving', 240, 26),
      _food('Fish curry', 'Protein', '1 serving', 210, 24),
      _food('Curd', 'Dairy', '1 cup', 150, 8),
      _food('Rajma', 'Legumes', '1 cup', 230, 15),
      _food('Soybeans', 'Legumes', '1 cup', 280, 28),
      _food('Paneer', 'Dairy', '100 g', 265, 18),
      _food('Oats', 'Breakfast', '1 bowl', 180, 6),
      _food('Seasonal fruit', 'Fruit', '1 medium', 90, 1),
    ];
    await _database.batch(
      (batch) => batch.insertAll(_database.foodItems, seedFoods),
    );
    final foods = await _database.select(_database.foodItems).get();
    final ids = {for (final food in foods) food.name: food.id};
    final seedMeals = <MealsCompanion>[
      _meal('Oats with seasonal fruit', 'breakfast', ids['Oats']!),
      _meal('Egg and roti', 'breakfast', ids['Boiled egg']!),
      _meal('Dal bhat with tarkari', 'lunch', ids['Dal bhat tarkari']!),
      _meal('Rajma and rice', 'lunch', ids['Rajma']!),
      _meal('Seasonal fruit', 'snack', ids['Seasonal fruit']!),
      _meal('Curd', 'snack', ids['Curd']!),
      _meal('Chicken with saag and roti', 'dinner', ids['Chicken curry']!),
      _meal('Paneer and vegetable tarkari', 'dinner', ids['Paneer']!),
    ];
    await _database.batch(
      (batch) => batch.insertAll(_database.meals, seedMeals),
    );
  }

  FoodItemsCompanion _food(
    String name,
    String category,
    String serving,
    double calories,
    double protein,
  ) => FoodItemsCompanion.insert(
    name: name,
    category: category,
    servingDescription: serving,
    calories: calories,
    proteinGrams: protein,
    nutritionVerified: const Value(false),
  );

  MealsCompanion _meal(String title, String type, int foodId) =>
      MealsCompanion.insert(
        title: title,
        mealType: type,
        foodItemId: Value(foodId),
        instructions: const Value('Nutrition values are estimates.'),
      );

  Future<void> _seedExercises() async {
    await _database.batch((batch) {
      batch.insertAll(_database.exercises, [
        ExercisesCompanion.insert(
          name: 'Brisk walk',
          category: 'Walking',
          instructions:
              'Walk at a comfortable pace. Slow down if you feel pain.',
          durationMinutes: 20,
        ),
        ExercisesCompanion.insert(
          name: 'Chair squats',
          category: 'Strength',
          instructions:
              'Sit back toward a stable chair, then stand. Stop if painful.',
          durationMinutes: 8,
          sets: Value(2),
          repetitions: Value(8),
        ),
        ExercisesCompanion.insert(
          name: 'Wall push-ups',
          category: 'Strength',
          instructions:
              'Keep your body straight and press gently away from a wall.',
          durationMinutes: 6,
          sets: Value(2),
          repetitions: Value(8),
        ),
        ExercisesCompanion.insert(
          name: 'Gentle stretching',
          category: 'Recovery',
          instructions:
              'Move gently without bouncing. Skip any painful movement.',
          durationMinutes: 10,
        ),
      ]);
    });
  }

  @override
  Future<domain.UserProfile> loadProfile() async {
    final row = await (_database.select(
      _database.userProfiles,
    )..where((profile) => profile.id.equals(1))).getSingle();
    return domain.UserProfile(
      displayName: row.displayName,
      age: row.age,
      currentWeightKg: row.currentWeightKg,
      heightCm: row.heightCm,
      targetWeightKg: row.targetWeightKg,
      dietaryPreference: domain.DietaryPreference.values.byName(
        row.dietaryPreference,
      ),
      isOnboardingComplete: row.onboardingComplete,
      sex: row.sex == null ? null : domain.Sex.values.byName(row.sex!),
      activityLevel: row.activityLevel == null
          ? null
          : domain.ActivityLevel.values.byName(row.activityLevel!),
      targetDate: row.targetDate,
    );
  }

  @override
  Future<void> saveProfile(domain.UserProfile profile) async {
    await (_database.update(
      _database.userProfiles,
    )..where((row) => row.id.equals(1))).write(
      UserProfilesCompanion(
        displayName: Value(profile.displayName),
        age: Value(profile.age),
        currentWeightKg: Value(profile.currentWeightKg),
        heightCm: Value(profile.heightCm),
        targetWeightKg: Value(profile.targetWeightKg),
        dietaryPreference: Value(profile.dietaryPreference.name),
        sex: Value(profile.sex?.name),
        activityLevel: Value(profile.activityLevel?.name),
        targetDate: Value(profile.targetDate),
        onboardingComplete: const Value(true),
      ),
    );
  }

  @override
  Future<String?> loadThemePreference() async {
    final preference = await (_database.select(
      _database.userPreferences,
    )..where((row) => row.key.equals('theme_mode'))).getSingleOrNull();
    return preference?.value;
  }

  @override
  Future<void> saveThemePreference(String themeMode) async {
    await _database
        .into(_database.userPreferences)
        .insertOnConflictUpdate(
          UserPreferencesCompanion.insert(key: 'theme_mode', value: themeMode),
        );
  }

  @override
  Future<List<domain.RoutineActivity>> loadRoutine(DateTime date) async {
    final rows = await _database.select(_database.routineActivities).get();
    final recurring = await _database
        .select(_database.routineActivityRepeatDays)
        .get();
    final daysByActivity = <int, Set<int>>{};
    for (final item in recurring) {
      daysByActivity.putIfAbsent(item.activityId, () => {}).add(item.weekday);
    }
    final completions =
        await (_database.select(_database.routineCompletions)..where(
              (row) => row.scheduledDate.isBetweenValues(
                DateTime(date.year, date.month, date.day),
                DateTime(date.year, date.month, date.day, 23, 59, 59, 999),
              ),
            ))
            .get();
    final statuses = {
      for (final completion in completions)
        completion.activityId: completion.status,
    };
    return rows
        .where((row) {
          final days = daysByActivity[row.id] ?? const <int>{};
          return days.isEmpty
              ? _sameDay(row.startAt, date)
              : days.contains(date.weekday);
        })
        .map(
          (row) => _toRoutine(
            row,
            statuses[row.id],
            daysByActivity[row.id] ?? const {},
          ),
        )
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  @override
  Future<List<domain.RoutineActivity>> loadAllRoutineActivities() async {
    final rows = await _database.select(_database.routineActivities).get();
    final recurring = await _database
        .select(_database.routineActivityRepeatDays)
        .get();
    final daysByActivity = <int, Set<int>>{};
    for (final item in recurring) {
      daysByActivity.putIfAbsent(item.activityId, () => {}).add(item.weekday);
    }
    return rows
        .map((row) => _toRoutine(row, null, daysByActivity[row.id] ?? const {}))
        .toList();
  }

  domain.RoutineActivity _toRoutine(
    RoutineActivity row, [
    String? status,
    Set<int> repeatDays = const {},
  ]) => domain.RoutineActivity(
    id: row.id,
    title: row.title,
    type: domain.RoutineType.values.byName(row.activityType),
    startAt: row.startAt,
    durationMinutes: row.durationMinutes,
    repeatDays: repeatDays,
    notificationEnabled: row.notificationEnabled,
    status: domain.ActivityStatus.values.byName(status ?? 'pending'),
  );

  @override
  Future<void> saveRoutine({
    int? id,
    required String title,
    required domain.RoutineType type,
    required DateTime startAt,
    required int durationMinutes,
    required Set<int> repeatDays,
    required bool notificationEnabled,
  }) async {
    final companion = RoutineActivitiesCompanion(
      title: Value(title),
      activityType: Value(type.name),
      startAt: Value(startAt),
      durationMinutes: Value(durationMinutes),
      repeatDays: const Value(''),
      notificationEnabled: Value(notificationEnabled),
    );
    await _database.transaction(() async {
      final routineId =
          id ??
          await _database.into(_database.routineActivities).insert(companion);
      if (id != null) {
        await (_database.update(
          _database.routineActivities,
        )..where((row) => row.id.equals(id))).write(companion);
      }
      await (_database.delete(
        _database.routineActivityRepeatDays,
      )..where((row) => row.activityId.equals(routineId))).go();
      await _database.batch((batch) {
        batch.insertAll(
          _database.routineActivityRepeatDays,
          repeatDays
              .map(
                (weekday) => RoutineActivityRepeatDaysCompanion.insert(
                  activityId: routineId,
                  weekday: weekday,
                ),
              )
              .toList(),
        );
      });
    });
  }

  @override
  Future<void> setRoutineStatus(
    int id,
    DateTime date,
    domain.ActivityStatus status,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
    final existing =
        await (_database.select(_database.routineCompletions)..where(
              (row) =>
                  row.activityId.equals(id) &
                  row.scheduledDate.isBetweenValues(startOfDay, endOfDay),
            ))
            .getSingleOrNull();
    if (existing == null) {
      await _database
          .into(_database.routineCompletions)
          .insert(
            RoutineCompletionsCompanion.insert(
              activityId: id,
              scheduledDate: startOfDay,
              status: status.name,
            ),
          );
    } else {
      await (_database.update(_database.routineCompletions)
            ..where((row) => row.id.equals(existing.id)))
          .write(RoutineCompletionsCompanion(status: Value(status.name)));
    }
  }

  @override
  Future<void> deleteRoutine(int id) async {
    await (_database.delete(
      _database.routineActivities,
    )..where((row) => row.id.equals(id))).go();
  }

  @override
  Future<List<domain.Habit>> loadHabits(DateTime date) async {
    final habits = await (_database.select(
      _database.habits,
    )..where((habit) => habit.isActive.equals(true))).get();
    final completions =
        await (_database.select(_database.habitCompletions)..where(
              (row) => row.completedAt.isBetweenValues(
                DateTime(date.year, date.month, date.day),
                DateTime(date.year, date.month, date.day, 23, 59, 59, 999),
              ),
            ))
            .get();
    final doneIds = completions.map((entry) => entry.habitId).toSet();
    return habits
        .map(
          (habit) => domain.Habit(
            id: habit.id,
            title: habit.title,
            unit: habit.unit,
            target: habit.dailyTarget,
            completed: doneIds.contains(habit.id),
          ),
        )
        .toList();
  }

  @override
  Future<void> setHabitCompletion(
    int habitId,
    DateTime date,
    bool completed,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
    final query = _database.delete(_database.habitCompletions)
      ..where(
        (row) =>
            row.habitId.equals(habitId) &
            row.completedAt.isBetweenValues(startOfDay, endOfDay),
      );
    if (!completed) {
      await query.go();
      return;
    }
    final existing =
        await (_database.select(_database.habitCompletions)..where(
              (row) =>
                  row.habitId.equals(habitId) &
                  row.completedAt.isBetweenValues(startOfDay, endOfDay),
            ))
            .getSingleOrNull();
    if (existing == null) {
      await _database
          .into(_database.habitCompletions)
          .insert(
            HabitCompletionsCompanion.insert(
              habitId: habitId,
              completedAt: DateTime.now(),
            ),
          );
    }
  }

  @override
  Future<List<domain.FoodItem>> loadFoods() async {
    final rows = await _database.select(_database.foodItems).get();
    return rows.map(_toFood).toList();
  }

  domain.FoodItem _toFood(FoodItem row) => domain.FoodItem(
    id: row.id,
    name: row.name,
    category: row.category,
    servingDescription: row.servingDescription,
    calories: row.calories,
    proteinGrams: row.proteinGrams,
    nutritionVerified: row.nutritionVerified,
  );

  @override
  Future<List<domain.MealItem>> loadMeals() async {
    final query = _database.select(_database.meals).join([
      leftOuterJoin(
        _database.foodItems,
        _database.foodItems.id.equalsExp(_database.meals.foodItemId),
      ),
    ]);
    final rows = await query.get();
    return rows.map((row) {
      final meal = row.readTable(_database.meals);
      final food = row.readTableOrNull(_database.foodItems);
      return domain.MealItem(
        id: meal.id,
        title: meal.title,
        type: domain.MealType.values.byName(meal.mealType),
        food: food == null ? null : _toFood(food),
        instructions: meal.instructions,
        isCustom: meal.isCustom,
      );
    }).toList();
  }

  @override
  Future<List<domain.MealLog>> loadMealLogs(DateTime date) async {
    final query =
        _database.select(_database.mealEntries).join([
          innerJoin(
            _database.meals,
            _database.meals.id.equalsExp(_database.mealEntries.mealId),
          ),
          leftOuterJoin(
            _database.foodItems,
            _database.foodItems.id.equalsExp(_database.meals.foodItemId),
          ),
        ])..where(
          _database.mealEntries.loggedAt.isBetweenValues(
            DateTime(date.year, date.month, date.day),
            DateTime(date.year, date.month, date.day, 23, 59, 59, 999),
          ),
        );
    final rows = await query.get();
    return rows.map((row) {
      final entry = row.readTable(_database.mealEntries);
      final meal = row.readTable(_database.meals);
      final food = row.readTableOrNull(_database.foodItems);
      return domain.MealLog(
        id: entry.id,
        meal: domain.MealItem(
          id: meal.id,
          title: meal.title,
          type: domain.MealType.values.byName(meal.mealType),
          food: food == null ? null : _toFood(food),
          instructions: meal.instructions,
          isCustom: meal.isCustom,
        ),
        loggedAt: entry.loggedAt,
        servings: entry.servings,
        isConsumed: entry.isConsumed,
      );
    }).toList();
  }

  @override
  Future<void> logMeal(int mealId, DateTime date, double servings) async {
    await _database
        .into(_database.mealEntries)
        .insert(
          MealEntriesCompanion.insert(
            mealId: mealId,
            loggedAt: date,
            servings: Value(servings),
            isConsumed: Value(_sameDay(date, DateTime.now())),
          ),
        );
  }

  @override
  Future<void> markMealConsumed(int entryId, bool consumed) async {
    await (_database.update(_database.mealEntries)
          ..where((entry) => entry.id.equals(entryId)))
        .write(MealEntriesCompanion(isConsumed: Value(consumed)));
  }

  @override
  Future<void> updateMealServings(int entryId, double servings) async {
    await (_database.update(_database.mealEntries)
          ..where((entry) => entry.id.equals(entryId)))
        .write(MealEntriesCompanion(servings: Value(servings)));
  }

  @override
  Future<void> addCustomMeal({
    required String title,
    required domain.MealType type,
    required String servingDescription,
    required double calories,
    required double proteinGrams,
  }) async {
    await _database.transaction(() async {
      final foodId = await _database
          .into(_database.foodItems)
          .insert(
            FoodItemsCompanion.insert(
              name: title,
              category: 'Custom',
              servingDescription: servingDescription,
              calories: calories,
              proteinGrams: proteinGrams,
              nutritionVerified: const Value(false),
              isSeeded: const Value(false),
            ),
          );
      await _database
          .into(_database.meals)
          .insert(
            MealsCompanion.insert(
              title: title,
              mealType: type.name,
              foodItemId: Value(foodId),
              isCustom: const Value(true),
            ),
          );
    });
  }

  @override
  Future<List<domain.Exercise>> loadExercises() async {
    final rows = await _database.select(_database.exercises).get();
    return rows
        .map(
          (row) => domain.Exercise(
            id: row.id,
            name: row.name,
            category: row.category,
            instructions: row.instructions,
            durationMinutes: row.durationMinutes,
            sets: row.sets,
            repetitions: row.repetitions,
            restSeconds: row.restSeconds,
          ),
        )
        .toList();
  }

  @override
  Future<List<domain.WorkoutSession>> loadWorkoutSessions() async {
    final rows = await (_database.select(
      _database.workoutSessions,
    )..orderBy([(row) => OrderingTerm.desc(row.completedAt)])).get();
    return rows
        .map(
          (row) => domain.WorkoutSession(
            id: row.id,
            title: row.title,
            completedAt: row.completedAt,
            durationMinutes: row.durationMinutes,
            note: row.note,
          ),
        )
        .toList();
  }

  @override
  Future<List<domain.WorkoutPlan>> loadWorkoutPlans() async {
    final rows = await _database.select(_database.workoutPlans).get();
    final exerciseLinks = await _database
        .select(_database.workoutPlanExercises)
        .get();
    final scheduleDays = await _database
        .select(_database.workoutPlanDays)
        .get();
    final result = <domain.WorkoutPlan>[];
    for (final row in rows) {
      final linkedExercises =
          exerciseLinks.where((link) => link.workoutPlanId == row.id).toList()
            ..sort(
              (first, second) => first.position.compareTo(second.position),
            );
      result.add(
        domain.WorkoutPlan(
          id: row.id,
          title: row.title,
          exerciseIds: linkedExercises.map((link) => link.exerciseId).toList(),
          scheduledDays: scheduleDays
              .where((day) => day.workoutPlanId == row.id)
              .map((day) => day.weekday)
              .toSet(),
        ),
      );
    }
    return result;
  }

  @override
  Future<void> saveWorkoutPlan({
    int? id,
    required String title,
    required List<int> exerciseIds,
    required Set<int> scheduledDays,
  }) async {
    final companion = WorkoutPlansCompanion(
      title: Value(title),
      exerciseIds: const Value(''),
      scheduledDays: const Value(''),
    );
    await _database.transaction(() async {
      final planId =
          id ?? await _database.into(_database.workoutPlans).insert(companion);
      if (id != null) {
        await (_database.update(
          _database.workoutPlans,
        )..where((row) => row.id.equals(id))).write(companion);
      }
      await (_database.delete(
        _database.workoutPlanExercises,
      )..where((row) => row.workoutPlanId.equals(planId))).go();
      await (_database.delete(
        _database.workoutPlanDays,
      )..where((row) => row.workoutPlanId.equals(planId))).go();
      await _database.batch((batch) {
        batch.insertAll(_database.workoutPlanExercises, [
          for (var index = 0; index < exerciseIds.length; index++)
            WorkoutPlanExercisesCompanion.insert(
              workoutPlanId: planId,
              exerciseId: exerciseIds[index],
              position: index,
            ),
        ]);
        batch.insertAll(
          _database.workoutPlanDays,
          scheduledDays
              .map(
                (weekday) => WorkoutPlanDaysCompanion.insert(
                  workoutPlanId: planId,
                  weekday: weekday,
                ),
              )
              .toList(),
        );
      });
    });
  }

  @override
  Future<void> logWorkout(
    String title,
    int durationMinutes, {
    int? planId,
  }) async {
    await _database
        .into(_database.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            title: title,
            completedAt: DateTime.now(),
            durationMinutes: durationMinutes,
            workoutPlanId: Value(planId),
          ),
        );
  }

  @override
  Future<void> addCustomExercise({
    required String name,
    required String instructions,
    required int durationMinutes,
  }) async {
    await _database
        .into(_database.exercises)
        .insert(
          ExercisesCompanion.insert(
            name: name,
            category: 'Custom',
            instructions: instructions,
            durationMinutes: durationMinutes,
            isSeeded: const Value(false),
          ),
        );
  }

  @override
  Future<List<WeightEntry>> loadWeightEntries() async {
    final rows = await (_database.select(
      _database.weightEntries,
    )..orderBy([(row) => OrderingTerm.asc(row.loggedAt)])).get();
    return rows
        .map(
          (row) => WeightEntry(
            id: row.id,
            loggedAt: row.loggedAt,
            weightKg: row.weightKg,
            waistCm: row.waistCm,
            note: row.note,
          ),
        )
        .toList();
  }

  @override
  Future<void> addWeightEntry({
    required DateTime date,
    required double weightKg,
    double? waistCm,
    String? note,
  }) async {
    await _database
        .into(_database.weightEntries)
        .insert(
          WeightEntriesCompanion.insert(
            loggedAt: date,
            weightKg: weightKg,
            waistCm: Value(waistCm),
            note: Value(note),
          ),
        );
  }

  @override
  Future<List<ProgressPhoto>> loadProgressPhotos() async {
    final rows = await _database.select(_database.progressPhotos).get();
    return rows
        .map(
          (row) => ProgressPhoto(
            id: row.id,
            capturedAt: row.capturedAt,
            privatePath: row.privatePath,
          ),
        )
        .toList();
  }

  @override
  Future<void> addProgressPhoto(List<int> bytes, DateTime date) async {
    final directory = await getApplicationSupportDirectory();
    final privateDirectory = Directory(
      p.join(directory.path, 'progress_photos'),
    );
    await privateDirectory.create(recursive: true);
    final filename = 'fittrack_${date.microsecondsSinceEpoch}.jpg';
    final file = File(p.join(privateDirectory.path, filename));
    await file.writeAsBytes(bytes, flush: true);
    try {
      await _database
          .into(_database.progressPhotos)
          .insert(
            ProgressPhotosCompanion.insert(
              capturedAt: date,
              privatePath: file.path,
            ),
          );
    } on Object {
      await file.delete();
      rethrow;
    }
  }

  @override
  Future<void> deleteProgressPhoto(ProgressPhoto photo) async {
    final file = File(photo.privatePath);
    if (await file.exists()) await file.delete();
    await (_database.delete(
      _database.progressPhotos,
    )..where((row) => row.id.equals(photo.id))).go();
  }

  @override
  Future<Map<String, ReminderSetting>> loadNotificationSettings() async {
    final rows = await _database.select(_database.notificationSettings).get();
    return {
      for (final row in rows)
        if (row.category != '__quiet_hours')
          row.category: ReminderSetting(
            category: row.category,
            enabled: row.enabled,
            timeOfDay: row.timeOfDay ?? '08:00',
          ),
    };
  }

  @override
  Future<void> saveNotificationSetting(ReminderSetting setting) async {
    final existing = await (_database.select(
      _database.notificationSettings,
    )..where((row) => row.category.equals(setting.category))).getSingleOrNull();
    if (existing == null) {
      await _database
          .into(_database.notificationSettings)
          .insert(
            NotificationSettingsCompanion.insert(
              category: setting.category,
              enabled: Value(setting.enabled),
              timeOfDay: Value(setting.timeOfDay),
            ),
          );
    } else {
      await (_database.update(
        _database.notificationSettings,
      )..where((row) => row.id.equals(existing.id))).write(
        NotificationSettingsCompanion(
          enabled: Value(setting.enabled),
          timeOfDay: Value(setting.timeOfDay),
        ),
      );
    }
  }

  @override
  Future<QuietHours> loadQuietHours() async {
    final row =
        await (_database.select(_database.notificationSettings)
              ..where((setting) => setting.category.equals('__quiet_hours')))
            .getSingleOrNull();
    return QuietHours(
      enabled: row?.enabled ?? false,
      startMinutes: row?.quietStartMinutes ?? 22 * 60,
      endMinutes: row?.quietEndMinutes ?? 7 * 60,
    );
  }

  @override
  Future<void> saveQuietHours(QuietHours quietHours) async {
    final existing =
        await (_database.select(_database.notificationSettings)
              ..where((setting) => setting.category.equals('__quiet_hours')))
            .getSingleOrNull();
    final companion = NotificationSettingsCompanion(
      category: const Value('__quiet_hours'),
      enabled: Value(quietHours.enabled),
      quietStartMinutes: Value(quietHours.startMinutes),
      quietEndMinutes: Value(quietHours.endMinutes),
    );
    if (existing == null) {
      await _database.into(_database.notificationSettings).insert(companion);
    } else {
      await (_database.update(
        _database.notificationSettings,
      )..where((setting) => setting.id.equals(existing.id))).write(companion);
    }
  }
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

Set<int> _parseDays(String value) =>
    value.split(',').where((day) => day.isNotEmpty).map(int.parse).toSet();
