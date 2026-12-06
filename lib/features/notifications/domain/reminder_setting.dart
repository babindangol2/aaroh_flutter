class ReminderSetting {
  const ReminderSetting({
    required this.category,
    required this.enabled,
    required this.timeOfDay,
  });

  final String category;
  final bool enabled;
  final String timeOfDay;

  ReminderSetting copyWith({bool? enabled, String? timeOfDay}) =>
      ReminderSetting(
        category: category,
        enabled: enabled ?? this.enabled,
        timeOfDay: timeOfDay ?? this.timeOfDay,
      );
}

class QuietHours {
  const QuietHours({
    required this.enabled,
    required this.startMinutes,
    required this.endMinutes,
  });

  final bool enabled;
  final int startMinutes;
  final int endMinutes;
}
