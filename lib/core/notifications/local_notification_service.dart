import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/notifications/domain/reminder_setting.dart';
import '../../features/routine/domain/routine_activity.dart';

class LocalNotificationService {
  LocalNotificationService() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  Future<void> reconcile({
    required Iterable<ReminderSetting> settings,
    required QuietHours quietHours,
  }) async {
    await initialize();
    for (final setting in settings) {
      final id = notificationId(setting.category);
      if (!setting.enabled || _isInQuietHours(setting.timeOfDay, quietHours)) {
        await _plugin.cancel(id: id);
        continue;
      }
      await scheduleDaily(setting);
    }
  }

  Future<void> scheduleDaily(
    ReminderSetting setting, {
    QuietHours? quietHours,
  }) async {
    await initialize();
    if (quietHours != null && _isInQuietHours(setting.timeOfDay, quietHours)) {
      await cancel(setting.category);
      return;
    }
    final parsed = _parseTime(setting.timeOfDay);
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      parsed.$1,
      parsed.$2,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id: notificationId(setting.category),
      title: _titleFor(setting.category),
      body: 'A gentle reminder from FitTrack.',
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: setting.category,
    );
  }

  Future<void> scheduleRoutine(
    RoutineActivity activity, {
    required QuietHours quietHours,
  }) async {
    await initialize();
    final baseId = notificationId('routine_${activity.id}');
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: baseId + weekday);
    }
    if (!activity.notificationEnabled) return;
    final time =
        '${activity.startAt.hour.toString().padLeft(2, '0')}:'
        '${activity.startAt.minute.toString().padLeft(2, '0')}';
    if (_isInQuietHours(time, quietHours)) return;
    final selectedDays = activity.repeatDays.isEmpty
        ? {activity.startAt.weekday}
        : activity.repeatDays;
    for (final weekday in selectedDays) {
      final now = tz.TZDateTime.now(tz.local);
      var daysUntil = (weekday - now.weekday) % 7;
      final scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + daysUntil,
        activity.startAt.hour,
        activity.startAt.minute,
      );
      final nextOccurrence = scheduled.isAfter(now)
          ? scheduled
          : scheduled.add(const Duration(days: 7));
      await _plugin.zonedSchedule(
        id: baseId + weekday,
        title: activity.title,
        body:
            'Your scheduled ${activity.type.label.toLowerCase()} activity is coming up.',
        scheduledDate: nextOccurrence,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'routine:${activity.id}',
      );
    }
  }

  Future<void> snooze(
    String category, {
    Duration duration = const Duration(minutes: 10),
  }) async {
    await initialize();
    final now = tz.TZDateTime.now(tz.local);
    await _plugin.zonedSchedule(
      id: notificationId('${category}_snoozed'),
      title: _titleFor(category),
      body: 'Snoozed reminder from FitTrack.',
      scheduledDate: now.add(duration),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: category,
    );
  }

  Future<void> cancel(String category) async {
    await initialize();
    await _plugin.cancel(id: notificationId(category));
  }

  Future<void> cancelRoutine(int routineId) async {
    await initialize();
    final baseId = notificationId('routine_$routineId');
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: baseId + weekday);
    }
  }

  Future<void> scheduleCustom({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
  }) async {
    await initialize();
    final now = DateTime.now();
    if (!dateTime.isAfter(now)) {
      throw ArgumentError.value(dateTime, 'dateTime', 'Must be in the future.');
    }
    final scheduled = tz.TZDateTime.from(dateTime, tz.local);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static int notificationId(String value) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x3fffffff;
    }
    return hash;
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      'fittrack_reminders',
      'FitTrack reminders',
      channelDescription: 'Optional reminders for your personal routine.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  bool _isInQuietHours(String time, QuietHours quietHours) {
    if (!quietHours.enabled) return false;
    final (hour, minute) = _parseTime(time);
    final current = hour * 60 + minute;
    final start = quietHours.startMinutes;
    final end = quietHours.endMinutes;
    if (start == end) {
      return true;
    }
    return start < end
        ? current >= start && current < end
        : current >= start || current < end;
  }

  (int, int) _parseTime(String value) {
    final pieces = value.split(':');
    if (pieces.length != 2) {
      throw FormatException('Invalid reminder time: $value');
    }
    final hour = int.parse(pieces[0]);
    final minute = int.parse(pieces[1]);
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw FormatException('Invalid reminder time: $value');
    }
    return (hour, minute);
  }

  String _titleFor(String category) => switch (category) {
    'meal' => 'Meal reminder',
    'exercise' => 'Movement reminder',
    'walking' => 'Walking reminder',
    'water' => 'Hydration reminder',
    'learning' => 'FastAPI learning reminder',
    'sleep' => 'Wind-down reminder',
    _ => 'FitTrack reminder',
  };
}
