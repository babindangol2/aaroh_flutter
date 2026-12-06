import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';

class SettingsState {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.isSaving = false,
    this.error,
  });

  final ThemeMode themeMode;
  final bool isSaving;
  final Object? error;

  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? isSaving,
    Object? error,
    bool clearError = false,
  }) => SettingsState(
    themeMode: themeMode ?? this.themeMode,
    isSaving: isSaving ?? this.isSaving,
    error: clearError ? null : error ?? this.error,
  );
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(
    this._repository, {
    ThemeMode initialThemeMode = ThemeMode.system,
  }) : super(SettingsState(themeMode: initialThemeMode));

  final FitnessRepository _repository;

  Future<void> setThemeMode(ThemeMode themeMode) async {
    if (themeMode == state.themeMode && state.error == null) return;
    emit(
      state.copyWith(themeMode: themeMode, isSaving: true, clearError: true),
    );
    try {
      await _repository.saveThemePreference(themeMode.name);
      emit(state.copyWith(isSaving: false, clearError: true));
    } on Object catch (error) {
      emit(state.copyWith(isSaving: false, error: error));
    }
  }
}
