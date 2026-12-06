import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../domain/entities/user_profile.dart';

class ProfileState {
  const ProfileState({required this.profile, this.error});

  final UserProfile profile;
  final Object? error;

  bool get isOnboardingComplete => profile.isOnboardingComplete;
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository, UserProfile profile)
    : super(ProfileState(profile: profile));

  final FitnessRepository _repository;

  Future<void> saveProfile(UserProfile profile) async {
    try {
      final savedProfile = UserProfile(
        displayName: profile.displayName,
        age: profile.age,
        currentWeightKg: profile.currentWeightKg,
        heightCm: profile.heightCm,
        targetWeightKg: profile.targetWeightKg,
        dietaryPreference: profile.dietaryPreference,
        sex: profile.sex,
        activityLevel: profile.activityLevel,
        targetDate: profile.targetDate,
        isOnboardingComplete: true,
      );
      await _repository.saveProfile(savedProfile);
      emit(ProfileState(profile: savedProfile));
    } on Object catch (error) {
      emit(ProfileState(profile: state.profile, error: error));
    }
  }
}
