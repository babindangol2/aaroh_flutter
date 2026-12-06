import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../domain/progress_photo.dart';
import '../domain/weight_entry.dart';

class ProgressState {
  const ProgressState({
    this.entries = const [],
    this.photos = const [],
    this.isLoading = false,
    this.error,
  });

  final List<WeightEntry> entries;
  final List<ProgressPhoto> photos;
  final bool isLoading;
  final Object? error;

  double? get latestWeight => entries.isEmpty ? null : entries.last.weightKg;
}

class ProgressCubit extends Cubit<ProgressState> {
  ProgressCubit(this._repository) : super(const ProgressState()) {
    load();
  }

  final FitnessRepository _repository;

  Future<void> load() async {
    emit(
      ProgressState(
        entries: state.entries,
        photos: state.photos,
        isLoading: true,
      ),
    );
    try {
      final results = await Future.wait([
        _repository.loadWeightEntries(),
        _repository.loadProgressPhotos(),
      ]);
      emit(
        ProgressState(
          entries: results[0] as List<WeightEntry>,
          photos: results[1] as List<ProgressPhoto>,
        ),
      );
    } on Object catch (error) {
      emit(
        ProgressState(
          entries: state.entries,
          photos: state.photos,
          error: error,
        ),
      );
    }
  }

  Future<void> add({
    required DateTime date,
    required double weightKg,
    double? waistCm,
    String? note,
  }) async {
    try {
      await _repository.addWeightEntry(
        date: date,
        weightKg: weightKg,
        waistCm: waistCm,
        note: note,
      );
      await load();
    } on Object catch (error) {
      emit(
        ProgressState(
          entries: state.entries,
          photos: state.photos,
          error: error,
        ),
      );
    }
  }

  Future<void> addPhoto(List<int> bytes, DateTime date) async {
    try {
      await _repository.addProgressPhoto(bytes, date);
      await load();
    } on Object catch (error) {
      emit(
        ProgressState(
          entries: state.entries,
          photos: state.photos,
          error: error,
        ),
      );
    }
  }

  Future<void> deletePhoto(ProgressPhoto photo) async {
    try {
      await _repository.deleteProgressPhoto(photo);
      await load();
    } on Object catch (error) {
      emit(
        ProgressState(
          entries: state.entries,
          photos: state.photos,
          error: error,
        ),
      );
    }
  }
}
