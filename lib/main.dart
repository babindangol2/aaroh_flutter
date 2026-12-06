import 'package:flutter/material.dart';

import 'app/fittrack_app.dart';
import 'core/data/fitness_repository.dart';
import 'core/database/fit_track_database.dart' show FitTrackDatabase;
import 'core/notifications/local_notification_service.dart';
import 'features/profile/domain/entities/user_profile.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FitTrackBootstrap());
}

class FitTrackBootstrap extends StatefulWidget {
  const FitTrackBootstrap({super.key});

  @override
  State<FitTrackBootstrap> createState() => _FitTrackBootstrapState();
}

class _FitTrackBootstrapState extends State<FitTrackBootstrap> {
  late Future<_AppStartup> _startup = _openApp();

  Future<_AppStartup> _openApp() async {
    final database = FitTrackDatabase();
    final repository = DriftFitnessRepository(database);
    await repository.initialize();
    final profile = await repository.loadProfile();
    final themeMode = ThemeMode.values.byName(
      await repository.loadThemePreference() ?? ThemeMode.system.name,
    );
    final notifications = LocalNotificationService();
    await notifications.initialize();
    final settings = await repository.loadNotificationSettings();
    final quietHours = await repository.loadQuietHours();
    await notifications.reconcile(
      settings: settings.values,
      quietHours: quietHours,
    );
    for (final activity in await repository.loadAllRoutineActivities()) {
      await notifications.scheduleRoutine(activity, quietHours: quietHours);
    }
    return _AppStartup(repository, profile, themeMode, notifications);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppStartup>(
      future: _startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            title: 'FitTrack',
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 40),
                      const SizedBox(height: 12),
                      const Text('FitTrack could not open its local data.'),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => setState(() {
                          _startup = _openApp();
                        }),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final startup = snapshot.data;
        if (startup == null) {
          return const MaterialApp(
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return FitTrackApp(
          repository: startup.repository,
          initialProfile: startup.profile,
          initialThemeMode: startup.themeMode,
          notifications: startup.notifications,
        );
      },
    );
  }
}

class _AppStartup {
  const _AppStartup(
    this.repository,
    this.profile,
    this.themeMode,
    this.notifications,
  );

  final FitnessRepository repository;
  final UserProfile profile;
  final ThemeMode themeMode;
  final LocalNotificationService notifications;
}
