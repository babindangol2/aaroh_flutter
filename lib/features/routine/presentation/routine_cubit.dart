import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../../../core/notifications/local_notification_service.dart';
import '../domain/routine_activity.dart';

class RoutineState {
  const RoutineState({
    required this.date,
    this.activities = const [],
    this.isLoading = false,
    this.error,
  });

  final DateTime date;
  final List<RoutineActivity> activities;
  final bool isLoading;
  final Object? error;

  RoutineState copyWith({
    DateTime? date,
    List<RoutineActivity>? activities,
    bool? isLoading,
    Object? error,
    bool clearError = false,
  }) => RoutineState(
    date: date ?? this.date,
    activities: activities ?? this.activities,
    isLoading: isLoading ?? this.isLoading,
    error: clearError ? null : error ?? this.error,
  );
}

class RoutineCubit extends Cubit<RoutineState> {
  RoutineCubit(this._repository, this._notifications)
    : super(RoutineState(date: DateTime.now())) {
    load();
  }

  final FitnessRepository _repository;
  final LocalNotificationService _notifications;

  Future<void> load({DateTime? date}) async {
    final selectedDate = date ?? state.date;
    emit(state.copyWith(date: selectedDate, isLoading: true, clearError: true));
    try {
      final activities = await _repository.loadRoutine(selectedDate);
      emit(state.copyWith(activities: activities, isLoading: false));
    } on Object catch (error) {
      emit(state.copyWith(isLoading: false, error: error));
    }
  }

  Future<void> save({
    int? id,
    required String title,
    required RoutineType type,
    required DateTime startAt,
    required int durationMinutes,
    required Set<int> repeatDays,
    required bool notificationEnabled,
  }) async {
    try {
      await _repository.saveRoutine(
        id: id,
        title: title,
        type: type,
        startAt: startAt,
        durationMinutes: durationMinutes,
        repeatDays: repeatDays,
        notificationEnabled: notificationEnabled,
      );
      await load();
      final matches = (await _repository.loadAllRoutineActivities())
          .where(
            (activity) =>
                (id == null || activity.id == id) &&
                activity.title == title &&
                activity.startAt.hour == startAt.hour &&
                activity.startAt.minute == startAt.minute,
          )
          .toList();
      final saved = matches.isEmpty ? null : matches.last;
      if (saved != null) {
        if (saved.notificationEnabled) {
          final permissionGranted = await _notifications.requestPermission();
          if (!permissionGranted) {
            throw StateError(
              'Activity saved, but notification permission was not granted.',
            );
          }
        }
        await _notifications.scheduleRoutine(
          saved,
          quietHours: await _repository.loadQuietHours(),
        );
      }
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }

  Future<void> setStatus(int id, ActivityStatus status) async {
    try {
      await _repository.setRoutineStatus(id, state.date, status);
      await load();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }

  Future<void> delete(int id) async {
    try {
      await _repository.deleteRoutine(id);
      await _notifications.cancelRoutine(id);
      await load();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }
}
