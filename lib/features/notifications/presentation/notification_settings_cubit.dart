import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/fitness_repository.dart';
import '../../../core/notifications/local_notification_service.dart';
import '../domain/reminder_setting.dart';

const defaultReminderSettings = <String, ReminderSetting>{
  'meal': ReminderSetting(category: 'meal', enabled: false, timeOfDay: '08:00'),
  'exercise': ReminderSetting(
    category: 'exercise',
    enabled: false,
    timeOfDay: '18:00',
  ),
  'walking': ReminderSetting(
    category: 'walking',
    enabled: false,
    timeOfDay: '06:30',
  ),
  'water': ReminderSetting(
    category: 'water',
    enabled: false,
    timeOfDay: '11:00',
  ),
  'learning': ReminderSetting(
    category: 'learning',
    enabled: false,
    timeOfDay: '17:30',
  ),
  'sleep': ReminderSetting(
    category: 'sleep',
    enabled: false,
    timeOfDay: '22:00',
  ),
  'custom': ReminderSetting(
    category: 'custom',
    enabled: false,
    timeOfDay: '09:00',
  ),
};

class NotificationSettingsState {
  const NotificationSettingsState({
    this.settings = defaultReminderSettings,
    this.quietHours = const QuietHours(
      enabled: false,
      startMinutes: 22 * 60,
      endMinutes: 7 * 60,
    ),
    this.isLoading = false,
    this.permissionGranted,
    this.error,
  });

  final Map<String, ReminderSetting> settings;
  final QuietHours quietHours;
  final bool isLoading;
  final bool? permissionGranted;
  final Object? error;
}

class NotificationSettingsCubit extends Cubit<NotificationSettingsState> {
  NotificationSettingsCubit(this._repository, this._notifications)
    : super(const NotificationSettingsState()) {
    load();
  }

  final FitnessRepository _repository;
  final LocalNotificationService _notifications;

  Future<void> load() async {
    emit(
      NotificationSettingsState(
        settings: state.settings,
        quietHours: state.quietHours,
        isLoading: true,
      ),
    );
    try {
      final saved = await _repository.loadNotificationSettings();
      final quietHours = await _repository.loadQuietHours();
      emit(
        NotificationSettingsState(
          settings: {...defaultReminderSettings, ...saved},
          quietHours: quietHours,
        ),
      );
    } on Object catch (error) {
      emit(
        NotificationSettingsState(
          settings: state.settings,
          quietHours: state.quietHours,
          error: error,
        ),
      );
    }
  }

  Future<void> setEnabled(String category, bool enabled) async {
    if (enabled) {
      try {
        final granted = await _notifications.requestPermission();
        if (!granted) {
          emit(
            NotificationSettingsState(
              settings: state.settings,
              quietHours: state.quietHours,
              permissionGranted: false,
              error: StateError('Notification permission was not granted.'),
            ),
          );
          return;
        }
      } on Object catch (error) {
        emit(
          NotificationSettingsState(
            settings: state.settings,
            quietHours: state.quietHours,
            error: error,
          ),
        );
        return;
      }
    }
    final setting = state.settings[category]!;
    await _save(setting.copyWith(enabled: enabled));
  }

  Future<void> setTime(String category, String time) async {
    final setting = state.settings[category]!;
    await _save(setting.copyWith(timeOfDay: time));
  }

  Future<void> setQuietHours(QuietHours quietHours) async {
    try {
      await _repository.saveQuietHours(quietHours);
      final current = NotificationSettingsState(
        settings: state.settings,
        quietHours: quietHours,
      );
      emit(current);
      await _notifications.reconcile(
        settings: current.settings.values,
        quietHours: quietHours,
      );
      for (final activity in await _repository.loadAllRoutineActivities()) {
        await _notifications.scheduleRoutine(activity, quietHours: quietHours);
      }
    } on Object catch (error) {
      emit(
        NotificationSettingsState(
          settings: state.settings,
          quietHours: state.quietHours,
          error: error,
        ),
      );
    }
  }

  Future<void> snooze(String category) => _notifications.snooze(category);

  Future<void> _save(ReminderSetting setting) async {
    try {
      await _repository.saveNotificationSetting(setting);
      final settings = {...state.settings, setting.category: setting};
      emit(
        NotificationSettingsState(
          settings: settings,
          quietHours: state.quietHours,
          permissionGranted: state.permissionGranted,
        ),
      );
      if (setting.enabled) {
        await _notifications.scheduleDaily(
          setting,
          quietHours: state.quietHours,
        );
      } else {
        await _notifications.cancel(setting.category);
      }
    } on Object catch (error) {
      emit(
        NotificationSettingsState(
          settings: state.settings,
          quietHours: state.quietHours,
          error: error,
        ),
      );
    }
  }
}
