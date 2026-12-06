import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habibi/core/data/fitness_repository.dart';
import 'package:habibi/core/database/fit_track_database.dart' hide UserProfile;
import 'package:habibi/features/profile/domain/entities/user_profile.dart';
import 'package:habibi/features/routine/domain/routine_activity.dart';

void main() {
  late FitTrackDatabase database;
  late DriftFitnessRepository repository;

  setUp(() async {
    database = FitTrackDatabase(NativeDatabase.memory());
    repository = DriftFitnessRepository(database);
    await repository.initialize();
  });

  tearDown(() => database.close());

  test('daily routine matches the supplied timetable and seeds once', () async {
    final monday = DateTime(2026, 12, 7);
    final activities = await repository.loadRoutine(monday);
    expect(activities, hasLength(19));
    expect(
      activities.map((activity) => activity.title).toSet(),
      containsAll([
        'Wake up, drink water',
        'Brisk walking',
        'Home workout / stretching',
        'Healthy breakfast',
        'FastAPI learning',
        'FastAPI practice',
        'FastAPI hands-on project',
        'Review learning, prepare tomorrow',
        'Sleep',
      ]),
    );
    final sleep = activities.singleWhere(
      (activity) => activity.title == 'Sleep',
    );
    expect(sleep.startAt.hour, 22);
    expect(sleep.durationMinutes, 495);
    expect(sleep.repeatDays, {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    });
    expect(await repository.loadRoutine(DateTime(2026, 12, 12)), hasLength(19));

    await repository.initialize();
    expect(await repository.loadRoutine(monday), hasLength(19));
  });

  test('upgrades an existing weekday schedule to repeat every day', () async {
    final oldDays = {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    };
    final existing = await database.select(database.routineActivities).get();
    await database.transaction(() async {
      for (final activity in existing) {
        await (database.delete(
          database.routineActivityRepeatDays,
        )..where((row) => row.activityId.equals(activity.id))).go();
        await database.batch((batch) {
          batch.insertAll(
            database.routineActivityRepeatDays,
            oldDays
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
      await (database.delete(
        database.userPreferences,
      )..where((row) => row.key.equals('routine_schedule_template_v2'))).go();
    });

    await repository.initialize();

    expect(await repository.loadRoutine(DateTime(2026, 12, 12)), hasLength(19));
  });

  test(
    'routine weekdays and workout associations persist relationally',
    () async {
      final monday = DateTime(2026, 1, 5, 6, 30);
      await repository.saveRoutine(
        title: 'Test recurrence',
        type: RoutineType.exercise,
        startAt: monday,
        durationMinutes: 25,
        repeatDays: {DateTime.monday, DateTime.wednesday},
        notificationEnabled: false,
      );

      final routine = (await repository.loadAllRoutineActivities()).singleWhere(
        (activity) => activity.title == 'Test recurrence',
      );
      expect(routine.repeatDays, {DateTime.monday, DateTime.wednesday});
      expect(
        (await repository.loadRoutine(DateTime(2026, 1, 7)))
            .map((activity) => activity.title),
        contains('Test recurrence'),
      );
      expect(
        (await repository.loadRoutine(DateTime(2026, 1, 6)))
            .map((activity) => activity.title),
        isNot(contains('Test recurrence')),
      );

      final exercise = (await repository.loadExercises()).first;
      await repository.saveWorkoutPlan(
        title: 'Test plan',
        exerciseIds: [exercise.id],
        scheduledDays: {DateTime.tuesday, DateTime.thursday},
      );

      final plan = (await repository.loadWorkoutPlans()).singleWhere(
        (plan) => plan.title == 'Test plan',
      );
      expect(plan.exerciseIds, [exercise.id]);
      expect(plan.scheduledDays, {DateTime.tuesday, DateTime.thursday});
    },
  );

  test('meal portion updates persist and update nutrition totals', () async {
    final meal = (await repository.loadMeals()).firstWhere(
      (meal) => meal.food != null,
    );
    final today = DateTime.now();
    await repository.logMeal(meal.id, today, 1);
    final entry = (await repository.loadMealLogs(today)).single;

    await repository.updateMealServings(entry.id, 1.5);

    final updated = (await repository.loadMealLogs(today)).single;
    expect(updated.servings, 1.5);
    expect(updated.calories, meal.food!.calories * 1.5);
    expect(updated.proteinGrams, meal.food!.proteinGrams * 1.5);
  });

  test('initialization preserves a saved profile', () async {
    await repository.saveProfile(
      const UserProfile(
        displayName: 'FitTrack user',
        age: 31,
        currentWeightKg: 68,
        heightCm: 158,
        targetWeightKg: 60,
        dietaryPreference: DietaryPreference.both,
        isOnboardingComplete: true,
      ),
    );

    await repository.initialize();

    final profile = await repository.loadProfile();
    expect(profile.displayName, 'FitTrack user');
    expect(profile.age, 31);
    expect(profile.currentWeightKg, 68);
    expect(profile.isOnboardingComplete, isTrue);
  });

  test('theme preference persists across repository initialization', () async {
    await repository.saveThemePreference('dark');

    await repository.initialize();

    expect(await repository.loadThemePreference(), 'dark');
  });
}
