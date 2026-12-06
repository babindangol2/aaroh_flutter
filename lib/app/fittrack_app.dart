import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/data/fitness_repository.dart';
import '../core/notifications/local_notification_service.dart';
import '../features/meals/presentation/meals_cubit.dart';
import '../features/profile/domain/entities/user_profile.dart';
import '../features/profile/presentation/profile_cubit.dart';
import '../features/progress/presentation/progress_cubit.dart';
import '../features/notifications/presentation/notification_settings_cubit.dart';
import '../features/routine/presentation/routine_cubit.dart';
import '../features/routine/presentation/habits_cubit.dart';
import '../features/settings/presentation/settings_cubit.dart';
import '../features/workouts/presentation/workouts_cubit.dart';
import 'app_router.dart';
import 'theme/fittrack_theme.dart';

class FitTrackApp extends StatefulWidget {
  const FitTrackApp({
    required this.repository,
    required this.initialProfile,
    required this.initialThemeMode,
    required this.notifications,
    super.key,
  });

  final FitnessRepository repository;
  final UserProfile initialProfile;
  final ThemeMode initialThemeMode;
  final LocalNotificationService notifications;

  @override
  State<FitTrackApp> createState() => _FitTrackAppState();
}

class _FitTrackAppState extends State<FitTrackApp> {
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<FitnessRepository>.value(
      value: widget.repository,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => SettingsCubit(
              widget.repository,
              initialThemeMode: widget.initialThemeMode,
            ),
          ),
          BlocProvider(
            create: (_) =>
                ProfileCubit(widget.repository, widget.initialProfile),
          ),
          BlocProvider(
            create: (_) =>
                RoutineCubit(widget.repository, widget.notifications),
          ),
          BlocProvider(create: (_) => HabitsCubit(widget.repository)),
          BlocProvider(create: (_) => MealsCubit(widget.repository)),
          BlocProvider(create: (_) => WorkoutsCubit(widget.repository)),
          BlocProvider(create: (_) => ProgressCubit(widget.repository)),
          BlocProvider(
            create: (_) => NotificationSettingsCubit(
              widget.repository,
              widget.notifications,
            ),
          ),
        ],
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, settings) => MaterialApp.router(
            title: 'FitTrack',
            theme: FitTrackTheme.light,
            darkTheme: FitTrackTheme.dark,
            themeMode: settings.themeMode,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
