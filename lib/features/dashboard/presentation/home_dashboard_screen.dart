import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/dashboard_card.dart';
import '../../../features/profile/domain/entities/user_profile.dart';
import '../../../features/profile/domain/profile_metrics.dart';
import '../../../features/profile/presentation/profile_cubit.dart';
import '../../../features/meals/presentation/meals_cubit.dart';
import '../../../features/notifications/presentation/notification_settings_cubit.dart';
import '../../../features/notifications/domain/reminder_setting.dart';
import '../../../features/routine/domain/routine_activity.dart';
import '../../../features/routine/domain/habit.dart';
import '../../../features/routine/presentation/habits_cubit.dart';
import '../../../features/routine/presentation/routine_cubit.dart';
import '../../../features/workouts/domain/exercise.dart';
import '../../../features/workouts/presentation/workouts_cubit.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final profile = state.profile;
        final now = DateTime.now();
        final greeting = switch (now.hour) {
          < 12 => 'Good morning',
          < 17 => 'Good afternoon',
          _ => 'Good evening',
        };
        final name = profile.displayName.trim();
        final date = MaterialLocalizations.of(context).formatFullDate(now);
        final screenWidth = MediaQuery.sizeOf(context).width;

        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? greeting : '$greeting, $name',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      date,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (!state.isOnboardingComplete) ...[
                      const SizedBox(height: 20),
                      _ProfileSetupCard(
                        onPressed: () => context.push('/profile'),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _WeightGoalCard(profile: profile),
                    const SizedBox(height: 24),
                    Text(
                      'Today',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    _TodaySummaryGrid(screenWidth: screenWidth),
                    const SizedBox(height: 24),
                    Text(
                      'Quick actions',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _QuickAction(
                          icon: Icons.monitor_weight_outlined,
                          label: 'Add weight',
                          onPressed: () => context.go('/progress'),
                        ),
                        _QuickAction(
                          icon: Icons.restaurant_outlined,
                          label: 'Log a meal',
                          onPressed: () => context.go('/meals'),
                        ),
                        _QuickAction(
                          icon: Icons.directions_walk_outlined,
                          label: 'Log exercise',
                          onPressed: () => context.go('/workouts'),
                        ),
                        _QuickAction(
                          icon: Icons.add_task_rounded,
                          label: 'Plan activity',
                          onPressed: () => context.go('/routine'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileSetupCard extends StatelessWidget {
  const _ProfileSetupCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      color: colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Review your starting profile',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: colorScheme.onSecondaryContainer),
            ),
            const SizedBox(height: 6),
            Text(
              'Check your details and choose a goal date if you want one.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSecondaryContainer),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onPressed,
              child: const Text('Review profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightGoalCard extends StatelessWidget {
  const _WeightGoalCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final difference = profile.currentWeightKg - profile.targetWeightKg;
    final message = difference > 0
        ? '${_formatWeight(difference)} to your target'
        : difference == 0
        ? 'Your profile weight matches your target'
        : 'Target is ${_formatWeight(difference.abs())} above profile weight';
    final bmi = calculateBmi(
      weightKg: profile.currentWeightKg,
      heightCm: profile.heightCm,
    );

    return DashboardCard(
      icon: Icons.flag_outlined,
      title: 'Weight goal',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _WeightValue(
                label: 'Profile weight',
                value: profile.currentWeightKg,
              ),
              _WeightValue(
                label: 'Target weight',
                value: profile.targetWeightKg,
              ),
              if (bmi != null)
                _WeightValue(
                  label: 'BMI · screening only',
                  value: bmi,
                  unit: '',
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(
            'Profile details are not a weight history. Log dated weights to '
            'track changes over time.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightValue extends StatelessWidget {
  const _WeightValue({
    required this.label,
    required this.value,
    this.unit = 'kg',
  });

  final String label;
  final double value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 3),
        Text(
          unit.isEmpty ? value.toStringAsFixed(1) : _formatWeight(value),
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ],
    );
  }
}

class _MealsSummaryCard extends StatelessWidget {
  const _MealsSummaryCard({
    required this.calories,
    required this.protein,
    required this.count,
    required this.onPressed,
  });

  final double calories;
  final double protein;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      icon: Icons.restaurant_menu_outlined,
      title: 'Meals',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count == 0
                ? 'No meals logged today.'
                : '$count meal(s) logged today.',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DailyMetric(
                  label: 'Calories · estimate',
                  value: count == 0 ? '—' : '${calories.round()} kcal',
                ),
              ),
              Expanded(
                child: _DailyMetric(
                  label: 'Protein · estimate',
                  value: count == 0 ? '—' : '${protein.round()} g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onPressed, child: const Text('Open meals')),
        ],
      ),
    );
  }
}

class _MovementSummaryCard extends StatelessWidget {
  const _MovementSummaryCard({required this.sessions, required this.onPressed});

  final List<WorkoutSession> sessions;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todaysSessions = sessions.where(
      (session) =>
          session.completedAt.year == now.year &&
          session.completedAt.month == now.month &&
          session.completedAt.day == now.day,
    );
    final walkingMinutes = todaysSessions
        .where((session) => session.title.toLowerCase().contains('walk'))
        .fold(0, (total, session) => total + session.durationMinutes);
    final workoutMinutes = todaysSessions.fold(
      0,
      (total, session) => total + session.durationMinutes,
    );
    return DashboardCard(
      icon: Icons.directions_walk_outlined,
      title: 'Movement',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _DailyMetric(
                  label: 'Walking',
                  value: walkingMinutes == 0 ? '—' : '$walkingMinutes min',
                ),
              ),
              Expanded(
                child: _DailyMetric(
                  label: 'Workout',
                  value: workoutMinutes == 0 ? '—' : '$workoutMinutes min',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            todaysSessions.isEmpty
                ? 'Movement totals appear after you log a session.'
                : '${todaysSessions.length} workout session(s) completed.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          TextButton(onPressed: onPressed, child: const Text('Open workouts')),
        ],
      ),
    );
  }
}

class _DailyMetric extends StatelessWidget {
  const _DailyMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 3),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _TodaySummaryGrid extends StatelessWidget {
  const _TodaySummaryGrid({required this.screenWidth});

  final double screenWidth;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoutineCubit, RoutineState>(
      builder: (context, routineState) => BlocBuilder<MealsCubit, MealsState>(
        builder: (context, mealState) =>
            BlocBuilder<WorkoutsCubit, WorkoutsState>(
              builder: (context, workoutState) =>
                  BlocBuilder<HabitsCubit, HabitsState>(
                    builder: (context, habitState) =>
                        BlocBuilder<
                          NotificationSettingsCubit,
                          NotificationSettingsState
                        >(
                          builder: (context, notificationState) {
                            final columns = screenWidth >= 900 ? 2 : 1;
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                final spacing = 12.0;
                                final cardWidth = columns == 2
                                    ? (constraints.maxWidth - spacing) / 2
                                    : constraints.maxWidth;
                                return Wrap(
                                  spacing: spacing,
                                  runSpacing: spacing,
                                  children: [
                                    SizedBox(
                                      width: cardWidth,
                                      child: _ScheduleSummary(
                                        activities: routineState.activities,
                                        onOpen: () => context.go('/routine'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: cardWidth,
                                      child: _MealsSummaryCard(
                                        calories: mealState.calories,
                                        protein: mealState.proteinGrams,
                                        count: mealState.logs
                                            .where((entry) => entry.isConsumed)
                                            .length,
                                        onPressed: () => context.go('/meals'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: cardWidth,
                                      child: _MovementSummaryCard(
                                        sessions: workoutState.sessions,
                                        onPressed: () =>
                                            context.go('/workouts'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: cardWidth,
                                      child: _UpcomingReminderSummary(
                                        activities: routineState.activities,
                                        settings: notificationState.settings,
                                        onOpen: () => context.push('/settings'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: cardWidth,
                                      child: _HabitsSummary(
                                        habits: habitState.habits,
                                        onToggle: (habitId, value) => context
                                            .read<HabitsCubit>()
                                            .toggle(habitId, value),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                  ),
            ),
      ),
    );
  }
}

class _ScheduleSummary extends StatelessWidget {
  const _ScheduleSummary({required this.activities, required this.onOpen});

  final List<RoutineActivity> activities;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => DashboardCard(
    icon: Icons.calendar_today_outlined,
    title: 'Today’s schedule',
    child: activities.isEmpty
        ? _OpenFeatureText(
            message: 'No activities scheduled.',
            label: 'Plan your day',
            onPressed: onOpen,
          )
        : Column(
            children: [
              for (final activity in activities.take(3))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    activity.status == ActivityStatus.completed
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                  ),
                  title: Text(activity.title),
                  subtitle: Text(
                    '${TimeOfDay.fromDateTime(activity.startAt).format(context)} · ${activity.durationMinutes} min',
                  ),
                  onTap: () => context.read<RoutineCubit>().setStatus(
                    activity.id,
                    activity.status == ActivityStatus.completed
                        ? ActivityStatus.pending
                        : ActivityStatus.completed,
                  ),
                ),
              TextButton(
                onPressed: onOpen,
                child: const Text('View full schedule'),
              ),
            ],
          ),
  );
}

class _UpcomingReminderSummary extends StatelessWidget {
  const _UpcomingReminderSummary({
    required this.activities,
    required this.settings,
    required this.onOpen,
  });

  final List<RoutineActivity> activities;
  final Map<String, ReminderSetting> settings;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = activities.where(
      (activity) =>
          activity.notificationEnabled &&
          (activity.startAt.hour > now.hour ||
              (activity.startAt.hour == now.hour &&
                  activity.startAt.minute > now.minute)),
    );
    final next = upcoming.isEmpty ? null : upcoming.first;
    final enabledReminder = settings.values
        .where((setting) => setting.enabled)
        .toList();
    final title = next != null
        ? next.title
        : enabledReminder.isEmpty
        ? 'No reminders enabled'
        : 'Daily reminder set';
    final time = next != null
        ? TimeOfDay.fromDateTime(next.startAt).format(context)
        : enabledReminder.isEmpty
        ? 'Choose optional reminders in settings.'
        : '${enabledReminder.length} scheduled · timing may vary';
    return DashboardCard(
      icon: Icons.notifications_none_rounded,
      title: 'Upcoming reminder',
      child: _OpenFeatureText(
        message: next == null ? title : '$title · $time',
        label: next == null
            ? (time.startsWith('Choose') ? 'Set reminders' : 'View reminders')
            : 'View routine',
        onPressed: onOpen,
      ),
    );
  }
}

class _HabitsSummary extends StatelessWidget {
  const _HabitsSummary({required this.habits, required this.onToggle});

  final List<Habit> habits;
  final void Function(int id, bool completed) onToggle;

  @override
  Widget build(BuildContext context) => DashboardCard(
    icon: Icons.check_circle_outline_rounded,
    title: 'Daily habits',
    child: habits.isEmpty
        ? const Text('No habits available yet.')
        : Column(
            children: [
              for (final habit in habits)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(habit.title),
                  value: habit.completed,
                  onChanged: (value) => onToggle(habit.id, value ?? false),
                ),
            ],
          ),
  );
}

class _OpenFeatureText extends StatelessWidget {
  const _OpenFeatureText({
    required this.message,
    required this.label,
    required this.onPressed,
  });

  final String message;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(message),
      const SizedBox(height: 4),
      TextButton(onPressed: onPressed, child: Text(label)),
    ],
  );
}

String _formatWeight(double value) =>
    '${value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1)} kg';
