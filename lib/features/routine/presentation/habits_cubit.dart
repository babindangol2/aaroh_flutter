import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../domain/habit.dart';

class HabitsState {
  const HabitsState({required this.date, this.habits = const [], this.error});

  final DateTime date;
  final List<Habit> habits;
  final Object? error;
}

class HabitsCubit extends Cubit<HabitsState> {
  HabitsCubit(this._repository) : super(HabitsState(date: DateTime.now())) {
    load();
  }

  final FitnessRepository _repository;

  Future<void> load() async {
    try {
      emit(
        HabitsState(
          date: state.date,
          habits: await _repository.loadHabits(state.date),
        ),
      );
    } on Object catch (error) {
      emit(HabitsState(date: state.date, habits: state.habits, error: error));
    }
  }

  Future<void> toggle(int habitId, bool completed) async {
    try {
      await _repository.setHabitCompletion(habitId, state.date, completed);
      await load();
    } on Object catch (error) {
      emit(HabitsState(date: state.date, habits: state.habits, error: error));
    }
  }
}
