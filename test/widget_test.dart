import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habibi/app/fittrack_app.dart';
import 'package:habibi/core/data/fitness_repository.dart';
import 'package:habibi/core/database/fit_track_database.dart';
import 'package:habibi/core/notifications/local_notification_service.dart';

void main() {
  testWidgets('primary destinations and settings are reachable', (
    tester,
  ) async {
    final dependencies = await _createTestApp();
    addTearDown(dependencies.database.close);
    await tester.pumpWidget(dependencies.widget);
    await tester.pumpAndSettle();

    expect(find.text('Weight goal'), findsOneWidget);
    expect(find.text('70 kg'), findsOneWidget);
    expect(find.text('60 kg'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Meals'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Plan nourishing meals, one day at a time.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
  });

  testWidgets('profile edits persist and update the dashboard goal summary', (
    tester,
  ) async {
    final dependencies = await _createTestApp();
    addTearDown(dependencies.database.close);
    await tester.pumpWidget(dependencies.widget);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Build a plan around you'), findsOneWidget);

    final targetWeightField = find.byKey(
      const ValueKey('profile-target-weight'),
    );
    await tester.ensureVisible(targetWeightField);
    await tester.enterText(targetWeightField, '62');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('62 kg'), findsOneWidget);
    expect(find.text('Review your starting profile'), findsNothing);
    expect((await dependencies.repository.loadProfile()).targetWeightKg, 62);
  });

  testWidgets('routine, workout, and progress screens show real app states', (
    tester,
  ) async {
    final dependencies = await _createTestApp();
    addTearDown(dependencies.database.close);
    await tester.pumpWidget(dependencies.widget);
    await tester.pumpAndSettle();

    await _openDestination(tester, 'Routine');
    expect(find.text('Make space for what matters.'), findsOneWidget);
    expect(find.text('Morning walk'), findsOneWidget);

    await _openDestination(tester, 'Workouts');
    expect(find.text('Move at your pace. No gym required.'), findsOneWidget);
    expect(find.text('Exercise library'), findsOneWidget);

    await _openDestination(tester, 'Progress');
    expect(find.text('Your history starts here'), findsOneWidget);
    expect(find.text('No weight entries yet'), findsOneWidget);
  });

  testWidgets('profile form rejects an invalid age', (tester) async {
    final dependencies = await _createTestApp();
    addTearDown(dependencies.database.close);
    await tester.pumpWidget(dependencies.widget);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    final ageField = find.byKey(const ValueKey('profile-age'));
    await tester.ensureVisible(ageField);
    await tester.enterText(ageField, '0');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Enter an age from 1 to 120.'), findsOneWidget);
    expect(find.text('Build a plan around you'), findsOneWidget);
  });

  testWidgets('settings can switch the app to dark theme', (tester) async {
    final dependencies = await _createTestApp();
    addTearDown(dependencies.database.close);
    await tester.pumpWidget(dependencies.widget);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}

Future<void> _openDestination(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<_TestApp> _createTestApp() async {
  final database = FitTrackDatabase(NativeDatabase.memory());
  final repository = DriftFitnessRepository(database);
  await repository.initialize();
  final profile = await repository.loadProfile();
  return _TestApp(
    database: database,
    repository: repository,
    widget: FitTrackApp(
      repository: repository,
      initialProfile: profile,
      initialThemeMode: ThemeMode.system,
      notifications: LocalNotificationService(),
    ),
  );
}

class _TestApp {
  const _TestApp({
    required this.database,
    required this.repository,
    required this.widget,
  });

  final FitTrackDatabase database;
  final DriftFitnessRepository repository;
  final Widget widget;
}
