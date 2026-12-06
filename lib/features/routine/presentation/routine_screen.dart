import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/error_notice.dart';
import '../../../core/widgets/empty_state_panel.dart';
import '../../../features/routine/domain/routine_activity.dart';
import 'routine_cubit.dart';

class RoutineScreen extends StatelessWidget {
  const RoutineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoutineCubit, RoutineState>(
      builder: (context, state) {
        final cubit = context.read<RoutineCubit>();
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _editActivity(context, state),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add activity'),
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 850),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                  children: [
                    Text(
                      'Make space for what matters.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    _DateSelector(
                      date: state.date,
                      onSelected: (date) => cubit.load(date: date),
                    ),
                    const SizedBox(height: 12),
                    if (state.error != null)
                      ErrorNotice(
                        message:
                            'Could not save or load this routine: ${state.error}',
                        onRetry: cubit.load,
                      ),
                    if (state.isLoading && state.activities.isEmpty)
                      const LinearProgressIndicator(),
                    if (!state.isLoading && state.activities.isEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.only(top: 72),
                        child: EmptyStatePanel(
                          icon: Icons.event_available_outlined,
                          title: 'No activities scheduled',
                          message: 'Add an activity to plan this day.',
                        ),
                      ),
                      Center(
                        child: TextButton.icon(
                          onPressed: () =>
                              cubit.load(date: _nextDay(state.date)),
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(
                            'View next day · ${MaterialLocalizations.of(context).formatShortDate(_nextDay(state.date))}',
                          ),
                        ),
                      ),
                    ],
                    for (final activity in state.activities)
                      _ActivityTile(
                        activity: activity,
                        onEdit: () => _editActivity(context, state, activity),
                        onReschedule: () =>
                            _editActivity(context, state, activity, true),
                        onStatusChanged: (status) =>
                            cubit.setStatus(activity.id, status),
                        onDelete: () => _confirmDelete(context, activity),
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

  Future<void> _editActivity(
    BuildContext context,
    RoutineState state, [
    RoutineActivity? activity,
    bool markRescheduled = false,
  ]) async {
    final cubit = context.read<RoutineCubit>();
    await showDialog<void>(
      context: context,
      builder: (_) => _RoutineEditor(
        activity: activity,
        date: state.date,
        existingActivities: state.activities,
        onSave: (values) async {
          await cubit.save(
            id: activity?.id,
            title: values.title,
            type: values.type,
            startAt: values.startAt,
            durationMinutes: values.durationMinutes,
            repeatDays: values.repeatDays,
            notificationEnabled: values.notificationEnabled,
          );
          if (markRescheduled && activity != null) {
            await cubit.setStatus(activity.id, ActivityStatus.rescheduled);
          }
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    RoutineActivity activity,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text('Remove "${activity.title}" from your routine?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<RoutineCubit>().delete(activity.id);
    }
  }
}

DateTime _nextDay(DateTime date) =>
    DateTime(date.year, date.month, date.day).add(const Duration(days: 1));

class _DateSelector extends StatelessWidget {
  const _DateSelector({required this.date, required this.onSelected});

  final DateTime date;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final label = MaterialLocalizations.of(context).formatMediumDate(date);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.calendar_month_outlined),
        title: Text(label),
        subtitle: const Text('Tap to choose another day'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () async {
          final now = DateTime.now();
          final selected = await showDatePicker(
            context: context,
            initialDate: date,
            firstDate: DateTime(now.year - 1),
            lastDate: DateTime(now.year + 5),
          );
          if (selected != null) onSelected(selected);
        },
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.activity,
    required this.onEdit,
    required this.onReschedule,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final RoutineActivity activity;
  final VoidCallback onEdit;
  final VoidCallback onReschedule;
  final ValueChanged<ActivityStatus> onStatusChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay.fromDateTime(activity.startAt).format(context);
    final completed = activity.status == ActivityStatus.completed;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: Icon(
          _activityIcon(activity.type),
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          activity.title,
          style: TextStyle(
            decoration: completed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          '$time · ${activity.durationMinutes} min · ${activity.type.label}'
          '${activity.notificationEnabled ? ' · Reminder on' : ''}',
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Activity actions',
          onSelected: (value) {
            switch (value) {
              case 'complete':
                onStatusChanged(ActivityStatus.completed);
              case 'skip':
                onStatusChanged(ActivityStatus.skipped);
              case 'pending':
                onStatusChanged(ActivityStatus.pending);
              case 'edit':
                onEdit();
              case 'reschedule':
                onReschedule();
              case 'delete':
                onDelete();
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'complete',
              child: Text('Mark completed'),
            ),
            const PopupMenuItem(value: 'skip', child: Text('Skip')),
            const PopupMenuItem(value: 'pending', child: Text('Reset status')),
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(value: 'reschedule', child: Text('Reschedule')),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
        onTap: () => onStatusChanged(
          completed ? ActivityStatus.pending : ActivityStatus.completed,
        ),
      ),
    );
  }
}

IconData _activityIcon(RoutineType type) => switch (type) {
  RoutineType.exercise => Icons.directions_walk_outlined,
  RoutineType.meal => Icons.restaurant_outlined,
  RoutineType.office => Icons.work_outline_rounded,
  RoutineType.learning => Icons.menu_book_outlined,
  RoutineType.sleep => Icons.bedtime_outlined,
  RoutineType.hydration => Icons.water_drop_outlined,
  RoutineType.custom => Icons.event_note_outlined,
};

class _RoutineValues {
  const _RoutineValues({
    required this.title,
    required this.type,
    required this.startAt,
    required this.durationMinutes,
    required this.repeatDays,
    required this.notificationEnabled,
  });

  final String title;
  final RoutineType type;
  final DateTime startAt;
  final int durationMinutes;
  final Set<int> repeatDays;
  final bool notificationEnabled;
}

class _RoutineEditor extends StatefulWidget {
  const _RoutineEditor({
    required this.date,
    required this.existingActivities,
    required this.onSave,
    this.activity,
  });

  final DateTime date;
  final List<RoutineActivity> existingActivities;
  final RoutineActivity? activity;
  final Future<void> Function(_RoutineValues values) onSave;

  @override
  State<_RoutineEditor> createState() => _RoutineEditorState();
}

class _RoutineEditorState extends State<_RoutineEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.activity?.title ?? '');
  late final _duration = TextEditingController(
    text: (widget.activity?.durationMinutes ?? 30).toString(),
  );
  late RoutineType _type = widget.activity?.type ?? RoutineType.custom;
  late DateTime _startAt =
      widget.activity?.startAt ??
      DateTime(widget.date.year, widget.date.month, widget.date.day, 6, 30);
  final Set<int> _repeatDays = {};
  late bool _notify = widget.activity?.notificationEnabled ?? false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repeatDays.addAll(widget.activity?.repeatDays ?? const {});
  }

  @override
  void dispose() {
    _title.dispose();
    _duration.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.activity == null ? 'New activity' : 'Edit activity'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _title,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Activity name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RoutineType>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: RoutineType.values
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(type.label),
                        ),
                      )
                      .toList(),
                  onChanged: (type) {
                    if (type != null) setState(() => _type = type);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Duration',
                    suffixText: 'minutes',
                  ),
                  validator: (value) {
                    final minutes = int.tryParse(value ?? '');
                    return minutes == null || minutes < 1 || minutes > 1440
                        ? 'Enter 1–1440 minutes.'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start time'),
                  subtitle: Text(
                    TimeOfDay.fromDateTime(_startAt).format(context),
                  ),
                  trailing: const Icon(Icons.schedule_outlined),
                  onTap: () async {
                    final selected = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(_startAt),
                    );
                    if (selected != null) {
                      setState(() {
                        _startAt = DateTime(
                          widget.date.year,
                          widget.date.month,
                          widget.date.day,
                          selected.hour,
                          selected.minute,
                        );
                      });
                    }
                  },
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Repeat on',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(
                          ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day - 1],
                        ),
                        selected: _repeatDays.contains(day),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _repeatDays.add(day);
                          } else {
                            _repeatDays.remove(day);
                          }
                        }),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reminder'),
                  value: _notify,
                  onChanged: (value) => setState(() => _notify = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final minutes = int.parse(_duration.text);
    final endMinute = _startAt.hour * 60 + _startAt.minute + minutes;
    final overlaps = widget.existingActivities.any((activity) {
      if (activity.id == widget.activity?.id) return false;
      final daysConflict =
          _repeatDays.isEmpty ||
          activity.repeatDays.isEmpty ||
          _repeatDays.intersection(activity.repeatDays).isNotEmpty;
      final start = activity.startAt.hour * 60 + activity.startAt.minute;
      final end = start + activity.durationMinutes;
      return daysConflict &&
          _startAt.hour * 60 + _startAt.minute < end &&
          start < endMinute;
    });
    if (overlaps) {
      final saveAnyway = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Schedule conflict'),
          content: const Text(
            'This activity overlaps another item in your routine. Save anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Go back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save anyway'),
            ),
          ],
        ),
      );
      if (saveAnyway != true || !mounted) return;
    }
    setState(() => _saving = true);
    await widget.onSave(
      _RoutineValues(
        title: _title.text.trim(),
        type: _type,
        startAt: _startAt,
        durationMinutes: minutes,
        repeatDays: _repeatDays,
        notificationEnabled: _notify,
      ),
    );
    if (mounted) Navigator.pop(context);
  }
}
