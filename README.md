# FitTrack

FitTrack is an offline-first Flutter app for personal fitness, meals, routines,
and gradual weight tracking on Android and iOS. Data is stored locally with
Drift and SQLite; no account or cloud service is required.

## Run locally

```sh
flutter pub get
flutter run
```

## Features

- Five-tab navigation for Home, Routine, Meals, Workouts, and Progress
- Editable profile, dietary preferences, weight goal, and target date
- BMI as an informational screening metric; no crash-diet or calorie-target
  recommendations
- Recurring routine activities with completion status and optional reminders
- Meal planning with editable portions, estimated nutrition, and a shopping list
- Beginner home exercises, workout plans, and completion history
- Dated weight and waist logs, progress charts, and private on-device photos
- Optional local reminders, quiet hours, and notification permission handling
- Light/dark/system appearance preference saved locally
- Drift schema migrations and editable starter meals, exercises, habits, and
  routines

Meal nutrition values are estimates and are not medical advice. Notification
delivery time may vary by device; FitTrack uses inexact alarms and does not
request exact-alarm access. Progress charts use logged entries rather than
invented progress data.

## Development

Regenerate Drift database bindings after changing database tables:

```sh
dart run build_runner build
```

Run static analysis and tests:

```sh
flutter analyze
flutter test
```

Before publishing, replace the starter Android application ID and configure
the iOS bundle identifier and signing settings for the intended app publisher.
