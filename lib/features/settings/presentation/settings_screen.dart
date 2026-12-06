import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/error_notice.dart';
import '../../../core/widgets/section_header.dart';
import '../../../features/notifications/domain/reminder_setting.dart';
import '../../../features/notifications/presentation/notification_settings_cubit.dart';
import 'settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SectionHeader(
                  title: 'Personalize',
                  subtitle: 'Make FitTrack feel right for you.',
                ),
                const SizedBox(height: 12),
                Card(
                  child: BlocBuilder<SettingsCubit, SettingsState>(
                    builder: (context, settings) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (settings.error != null)
                            ErrorNotice(
                              message:
                                  'Appearance preference could not be saved: ${settings.error}',
                              onRetry: () => context
                                  .read<SettingsCubit>()
                                  .setThemeMode(settings.themeMode),
                            ),
                          Text(
                            'Appearance',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _ThemeChoice(
                                label: 'System',
                                mode: ThemeMode.system,
                                selectedMode: settings.themeMode,
                              ),
                              _ThemeChoice(
                                label: 'Light',
                                mode: ThemeMode.light,
                                selectedMode: settings.themeMode,
                              ),
                              _ThemeChoice(
                                label: 'Dark',
                                mode: ThemeMode.dark,
                                selectedMode: settings.themeMode,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const SectionHeader(
                  title: 'Reminders',
                  subtitle: 'Optional local notifications on this device.',
                ),
                const SizedBox(height: 12),
                BlocBuilder<
                  NotificationSettingsCubit,
                  NotificationSettingsState
                >(
                  builder: (context, notificationState) {
                    final cubit = context.read<NotificationSettingsCubit>();
                    final categories = {
                      'meal': ('Meals', Icons.restaurant_outlined),
                      'exercise': ('Exercise', Icons.fitness_center_outlined),
                      'walking': ('Walking', Icons.directions_walk_outlined),
                      'water': ('Water', Icons.water_drop_outlined),
                      'learning': (
                        'FastAPI learning',
                        Icons.menu_book_outlined,
                      ),
                      'sleep': ('Sleep', Icons.bedtime_outlined),
                      'custom': ('Custom', Icons.notifications_outlined),
                    };
                    return Column(
                      children: [
                        if (notificationState.error != null)
                          ErrorNotice(
                            message:
                                'Reminder settings could not be updated: ${notificationState.error}',
                            onRetry: cubit.load,
                          ),
                        Card(
                          child: Column(
                            children: [
                              for (final entry in categories.entries)
                                _ReminderSettingTile(
                                  category: entry.key,
                                  title: entry.value.$1,
                                  icon: entry.value.$2,
                                  setting:
                                      notificationState.settings[entry.key]!,
                                  onEnabled: (enabled) =>
                                      cubit.setEnabled(entry.key, enabled),
                                  onTimeChanged: (time) =>
                                      cubit.setTime(entry.key, time),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Column(
                            children: [
                              SwitchListTile(
                                title: const Text('Quiet hours'),
                                subtitle: const Text(
                                  'Suppress scheduled reminders during this time.',
                                ),
                                value: notificationState.quietHours.enabled,
                                onChanged: (enabled) => cubit.setQuietHours(
                                  QuietHours(
                                    enabled: enabled,
                                    startMinutes: notificationState
                                        .quietHours
                                        .startMinutes,
                                    endMinutes:
                                        notificationState.quietHours.endMinutes,
                                  ),
                                ),
                              ),
                              if (notificationState.quietHours.enabled)
                                ListTile(
                                  title: const Text('Quiet time'),
                                  subtitle: Text(
                                    '${_formatMinutes(notificationState.quietHours.startMinutes)} – ${_formatMinutes(notificationState.quietHours.endMinutes)}',
                                  ),
                                  trailing: const Icon(Icons.schedule_outlined),
                                  onTap: () async {
                                    final selected = await _selectQuietHours(
                                      context,
                                      notificationState.quietHours,
                                    );
                                    if (selected != null && context.mounted) {
                                      await cubit.setQuietHours(selected);
                                    }
                                  },
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Reminder timing is approximate. FitTrack schedules '
                          'inexact alarms to save battery and does not request '
                          'exact-alarm access. Notification permissions can be '
                          'changed later in your device settings.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => cubit.snooze('learning'),
                            icon: const Icon(Icons.snooze_rounded),
                            label: const Text(
                              'Snooze FastAPI reminder · 10 min',
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                const SectionHeader(title: 'Your account'),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: const Text('Profile and goals'),
                    subtitle: const Text('Personal details and preferences'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderSettingTile extends StatelessWidget {
  const _ReminderSettingTile({
    required this.category,
    required this.title,
    required this.icon,
    required this.setting,
    required this.onEnabled,
    required this.onTimeChanged,
  });

  final String category;
  final String title;
  final IconData icon;
  final ReminderSetting setting;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<String> onTimeChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text('Daily · ${setting.timeOfDay}'),
    onTap: () async {
      final parsed = setting.timeOfDay.split(':');
      final selected = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
          hour: int.parse(parsed[0]),
          minute: int.parse(parsed[1]),
        ),
      );
      if (selected != null) {
        onTimeChanged(
          '${selected.hour.toString().padLeft(2, '0')}:'
          '${selected.minute.toString().padLeft(2, '0')}',
        );
      }
    },
    trailing: Switch(value: setting.enabled, onChanged: onEnabled),
  );
}

Future<QuietHours?> _selectQuietHours(
  BuildContext context,
  QuietHours current,
) async {
  final start = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(
      hour: current.startMinutes ~/ 60,
      minute: current.startMinutes % 60,
    ),
    helpText: 'QUIET HOURS START',
  );
  if (start == null || !context.mounted) return null;
  final end = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(
      hour: current.endMinutes ~/ 60,
      minute: current.endMinutes % 60,
    ),
    helpText: 'QUIET HOURS END',
  );
  if (end == null) return null;
  return QuietHours(
    enabled: current.enabled,
    startMinutes: start.hour * 60 + start.minute,
    endMinutes: end.hour * 60 + end.minute,
  );
}

String _formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.label,
    required this.mode,
    required this.selectedMode,
  });

  final String label;
  final ThemeMode mode;
  final ThemeMode selectedMode;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: mode == selectedMode,
      onSelected: (_) => context.read<SettingsCubit>().setThemeMode(mode),
    );
  }
}
