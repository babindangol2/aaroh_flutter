import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'fit_track_database.g.dart';

@DriftDatabase(
  tables: [
    UserProfiles,
    UserPreferences,
    WeightEntries,
    ProgressPhotos,
    RoutineActivities,
    RoutineCompletions,
    RoutineActivityRepeatDays,
    FoodItems,
    Meals,
    MealEntries,
    Exercises,
    WorkoutPlans,
    WorkoutPlanExercises,
    WorkoutPlanDays,
    WorkoutSessions,
    Habits,
    HabitCompletions,
    NotificationSettings,
  ],
)
class FitTrackDatabase extends _$FitTrackDatabase {
  FitTrackDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(mealEntries, mealEntries.isConsumed);
        await migrator.createTable(progressPhotos);
      }
      if (from < 3) {
        await migrator.createTable(routineCompletions);
      }
      if (from < 4) {
        await migrator.createTable(routineActivityRepeatDays);
        await migrator.createTable(workoutPlanExercises);
        await migrator.createTable(workoutPlanDays);
      }
      if (from < 5) {
        await migrator.createTable(userPreferences);
      }
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    return NativeDatabase.createInBackground(
      File(p.join(directory.path, 'fittrack.sqlite')),
    );
  });
}
