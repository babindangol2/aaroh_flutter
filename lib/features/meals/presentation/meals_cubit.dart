import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../domain/meal_item.dart';

class MealsState {
  const MealsState({
    required this.date,
    this.meals = const [],
    this.logs = const [],
    this.isLoading = false,
    this.error,
  });

  final DateTime date;
  final List<MealItem> meals;
  final List<MealLog> logs;
  final bool isLoading;
  final Object? error;

  double get calories => logs
      .where((entry) => entry.isConsumed)
      .fold(0, (total, entry) => total + entry.calories);
  double get proteinGrams => logs
      .where((entry) => entry.isConsumed)
      .fold(0, (total, entry) => total + entry.proteinGrams);

  MealsState copyWith({
    DateTime? date,
    List<MealItem>? meals,
    List<MealLog>? logs,
    bool? isLoading,
    Object? error,
    bool clearError = false,
  }) => MealsState(
    date: date ?? this.date,
    meals: meals ?? this.meals,
    logs: logs ?? this.logs,
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : error ?? this.error,
  );
}

class MealsCubit extends Cubit<MealsState> {
  MealsCubit(this._repository) : super(MealsState(date: DateTime.now())) {
    load();
  }

  final FitnessRepository _repository;

  Future<void> load({DateTime? date}) async {
    final selectedDate = date ?? state.date;
    emit(state.copyWith(date: selectedDate, isLoading: true, clearError: true));
    try {
      final result = await Future.wait([
        _repository.loadMeals(),
        _repository.loadMealLogs(selectedDate),
      ]);
      emit(
        state.copyWith(
          meals: result[0] as List<MealItem>,
          logs: result[1] as List<MealLog>,
          isLoading: false,
        ),
      );
    } on Object catch (error) {
      emit(state.copyWith(isLoading: false, error: error));
    }
  }

  Future<void> log(int mealId, double servings, {DateTime? date}) async {
    try {
      await _repository.logMeal(mealId, date ?? state.date, servings);
      await load();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }

  Future<void> markConsumed(int entryId, bool consumed) async {
    try {
      await _repository.markMealConsumed(entryId, consumed);
      await load();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }

  Future<void> updateServings(int entryId, double servings) async {
    try {
      await _repository.updateMealServings(entryId, servings);
      await load();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }

  Future<void> addCustom({
    required String title,
    required MealType type,
    required String servingDescription,
    required double calories,
    required double proteinGrams,
  }) async {
    try {
      await _repository.addCustomMeal(
        title: title,
        type: type,
        servingDescription: servingDescription,
        calories: calories,
        proteinGrams: proteinGrams,
      );
      await load();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }
}
