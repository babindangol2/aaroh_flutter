import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/dashboard/presentation/home_dashboard_screen.dart';
import '../features/meals/presentation/meals_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/routine/presentation/routine_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/workouts/presentation/workouts_screen.dart';
import 'navigation/fittrack_shell.dart';
import 'navigation/primary_destinations.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createAppRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            FitTrackShell(navigationShell: navigationShell),
        branches: [
          for (final destination in primaryDestinations)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: destination.path,
                  builder: (context, state) => switch (destination.path) {
                    '/home' => const HomeDashboardScreen(),
                    '/routine' => const RoutineScreen(),
                    '/meals' => const MealsScreen(),
                    '/workouts' => const WorkoutsScreen(),
                    '/progress' => const ProgressScreen(),
                    _ => DestinationLanding(destination: destination),
                  },
                ),
              ],
            ),
        ],
      ),
      GoRoute(
        path: '/profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
