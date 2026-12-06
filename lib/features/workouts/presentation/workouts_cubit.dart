import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../domain/exercise.dart';

class WorkoutsState {
  const WorkoutsState({
    this.exercises = const [],
    this.sessions = const [],
    this.plans = const [],
    this.isLoading = false,
    this.error,
  });

  final List<Exercise> exercises;
  final List<WorkoutSession> sessions;
  final List<WorkoutPlan> plans;
  final bool isLoading;
  final Object? error;
}

class WorkoutsCubit extends Cubit<WorkoutsState> {
  WorkoutsCubit(this._repository) : super(const WorkoutsState()) {
    load();
  }

  final FitnessRepository _repository;

  Future<void> load() async {
    emit(
      WorkoutsState(
        exercises: state.exercises,
        sessions: state.sessions,
        plans: state.plans,
        isLoading: true,
      ),
    );
    try {
      final results = await Future.wait([
        _repository.loadExercises(),
        _repository.loadWorkoutSessions(),
        _repository.loadWorkoutPlans(),
      ]);
      emit(
        WorkoutsState(
          exercises: results[0] as List<Exercise>,
          sessions: results[1] as List<WorkoutSession>,
          plans: results[2] as List<WorkoutPlan>,
        ),
      );
    } on Object catch (error) {
      emit(
        WorkoutsState(
          exercises: state.exercises,
          sessions: state.sessions,
          plans: state.plans,
          error: error,
        ),
      );
    }
  }

  Future<void> complete(Exercise exercise, {int? planId}) async {
    try {
      await _repository.logWorkout(
        exercise.name,
        exercise.durationMinutes,
        planId: planId,
      );
      await load();
    } on Object catch (error) {
      emit(
        WorkoutsState(
          exercises: state.exercises,
          sessions: state.sessions,
          plans: state.plans,
          error: error,
        ),
      );
    }
  }

  Future<void> addCustom({
    required String name,
    required String instructions,
    required int durationMinutes,
  }) async {
    try {
      await _repository.addCustomExercise(
        name: name,
        instructions: instructions,
        durationMinutes: durationMinutes,
      );
      await load();
    } on Object catch (error) {
      emit(
        WorkoutsState(
          exercises: state.exercises,
          sessions: state.sessions,
          error: error,
          plans: state.plans,
        ),
      );
    }
  }

  Future<void> savePlan({
    int? id,
    required String title,
    required List<int> exerciseIds,
    required Set<int> scheduledDays,
  }) async {
    try {
      await _repository.saveWorkoutPlan(
        id: id,
        title: title,
        exerciseIds: exerciseIds,
        scheduledDays: scheduledDays,
      );
      await load();
    } on Object catch (error) {
      emit(
        WorkoutsState(
          exercises: state.exercises,
          sessions: state.sessions,
          plans: state.plans,
          error: error,
        ),
      );
    }
  }
}
