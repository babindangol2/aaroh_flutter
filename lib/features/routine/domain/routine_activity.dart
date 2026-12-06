enum RoutineType { exercise, meal, office, learning, sleep, hydration, custom }

enum ActivityStatus { pending, completed, skipped, rescheduled }

class RoutineActivity {
  const RoutineActivity({
    required this.id,
    required this.title,
    required this.type,
    required this.startAt,
    required this.durationMinutes,
    required this.repeatDays,
    required this.notificationEnabled,
    required this.status,
  });

  final int id;
  final String title;
  final RoutineType type;
  final DateTime startAt;
  final int durationMinutes;
  final Set<int> repeatDays;
  final bool notificationEnabled;
  final ActivityStatus status;
}

extension RoutineTypeLabel on RoutineType {
  String get label => switch (this) {
    RoutineType.exercise => 'Exercise',
    RoutineType.meal => 'Meal',
    RoutineType.office => 'Office',
    RoutineType.learning => 'Learning',
    RoutineType.sleep => 'Sleep',
    RoutineType.hydration => 'Hydration',
    RoutineType.custom => 'Custom',
  };
}

extension ActivityStatusLabel on ActivityStatus {
  String get label => switch (this) {
    ActivityStatus.pending => 'Pending',
    ActivityStatus.completed => 'Completed',
    ActivityStatus.skipped => 'Skipped',
    ActivityStatus.rescheduled => 'Rescheduled',
  };
}
