import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/dashboard_card.dart';
import '../../../core/widgets/empty_state_panel.dart';
import '../../../core/widgets/error_notice.dart';
import '../../../features/workouts/domain/exercise.dart';
import 'workouts_cubit.dart';

class WorkoutsScreen extends StatelessWidget {
  const WorkoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WorkoutsCubit, WorkoutsState>(
      builder: (context, state) {
        final cubit = context.read<WorkoutsCubit>();
        final todayPlans = state.plans
            .where(
              (plan) => plan.scheduledDays.contains(DateTime.now().weekday),
            )
            .toList();
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _createWeeklyPlan(context, state.exercises),
            icon: const Icon(Icons.calendar_month_outlined),
            label: const Text('Plan week'),
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                  children: [
                    Text(
                      'Move at your pace. No gym required.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    const _SafetyNotice(),
                    const SizedBox(height: 16),
                    if (state.error != null)
                      ErrorNotice(
                        message:
                            'Workout data could not be updated: ${state.error}',
                        onRetry: cubit.load,
                      ),
                    DashboardCard(
                      icon: Icons.today_outlined,
                      title: 'Today’s plan',
                      child: todayPlans.isEmpty
                          ? const Text('Rest day or no workout scheduled.')
                          : Column(
                              children: [
                                for (final plan in todayPlans)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(plan.title),
                                    subtitle: Text(
                                      '${plan.exerciseIds.length} exercise(s) · '
                                      'on ${plan.scheduledDays.length} day(s) this week',
                                    ),
                                    trailing: IconButton(
                                      tooltip: 'Complete today’s plan',
                                      onPressed: () async {
                                        for (final exerciseId
                                            in plan.exerciseIds) {
                                          final exercise = state.exercises
                                              .where(
                                                (item) => item.id == exerciseId,
                                              )
                                              .firstOrNull;
                                          if (exercise != null) {
                                            await cubit.complete(
                                              exercise,
                                              planId: plan.id,
                                            );
                                          }
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.check_circle_outline_rounded,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Exercise library',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _addExercise(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Custom'),
                        ),
                      ],
                    ),
                    if (state.isLoading && state.exercises.isEmpty)
                      const LinearProgressIndicator(),
                    if (state.exercises.isEmpty && !state.isLoading)
                      const EmptyStatePanel(
                        icon: Icons.fitness_center_outlined,
                        title: 'No exercises yet',
                        message: 'Add a custom movement or try again.',
                      ),
                    for (final exercise in state.exercises)
                      _ExerciseCard(
                        exercise: exercise,
                        onComplete: () => cubit.complete(exercise),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      'Recent sessions',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (state.sessions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Completed workouts will appear here.'),
                      )
                    else
                      for (final session in state.sessions.take(10))
                        ListTile(
                          leading: const Icon(
                            Icons.check_circle_outline_rounded,
                          ),
                          title: Text(session.title),
                          subtitle: Text(
                            '${MaterialLocalizations.of(context).formatMediumDate(session.completedAt)} · ${session.durationMinutes} min',
                          ),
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

  Future<void> _createWeeklyPlan(
    BuildContext context,
    List<Exercise> exercises,
  ) async {
    if (exercises.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _WorkoutPlanDialog(exercises: exercises),
    );
  }

  Future<void> _addExercise(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _CustomExerciseDialog(
        onSave: (name, instructions, duration) =>
            context.read<WorkoutsCubit>().addCustom(
              name: name,
              instructions: instructions,
              durationMinutes: duration,
            ),
      ),
    );
  }
}

class _SafetyNotice extends StatelessWidget {
  const _SafetyNotice();

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: const Padding(
      padding: EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.health_and_safety_outlined),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Start gently and build up gradually. Stop any movement that '
              'causes pain, and rest when you need to. Choose a different '
              'exercise if something does not feel right.',
            ),
          ),
        ],
      ),
    ),
  );
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise, required this.onComplete});

  final Exercise exercise;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ExpansionTile(
        leading: Icon(
          exercise.category == 'Walking'
              ? Icons.directions_walk_outlined
              : exercise.category == 'Recovery'
              ? Icons.self_improvement_outlined
              : Icons.fitness_center_outlined,
        ),
        title: Text(exercise.name),
        subtitle: Text(
          '${exercise.category} · ${exercise.durationMinutes} min',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(exercise.instructions),
          ),
          if (exercise.sets != null || exercise.repetitions != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${exercise.sets ?? 1} sets · ${exercise.repetitions ?? 0} reps · ${exercise.restSeconds}s rest',
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: onComplete,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Log complete'),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutPlanDialog extends StatefulWidget {
  const _WorkoutPlanDialog({required this.exercises});

  final List<Exercise> exercises;

  @override
  State<_WorkoutPlanDialog> createState() => _WorkoutPlanDialogState();
}

class _WorkoutPlanDialogState extends State<_WorkoutPlanDialog> {
  final _title = TextEditingController(text: 'Weekly movement plan');
  final Set<int> _selectedExercises = {};
  final Set<int> _selectedDays = {};

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Plan your week'),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Plan name'),
            ),
            const SizedBox(height: 16),
            Text(
              'Choose exercises',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final exercise in widget.exercises)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _selectedExercises.contains(exercise.id),
                title: Text(exercise.name),
                subtitle: Text('${exercise.durationMinutes} min'),
                onChanged: (selected) => setState(() {
                  if (selected == true) {
                    _selectedExercises.add(exercise.id);
                  } else {
                    _selectedExercises.remove(exercise.id);
                  }
                }),
              ),
            const SizedBox(height: 8),
            Text(
              'Schedule days',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: 4,
              children: [
                for (var day = 1; day <= 7; day++)
                  FilterChip(
                    label: Text(['M', 'T', 'W', 'T', 'F', 'S', 'S'][day - 1]),
                    selected: _selectedDays.contains(day),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedDays.add(day);
                      } else {
                        _selectedDays.remove(day);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Leave recovery days free; you can change your plan anytime.',
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _selectedExercises.isEmpty || _selectedDays.isEmpty
            ? null
            : () async {
                await context.read<WorkoutsCubit>().savePlan(
                  title: _title.text.trim().isEmpty
                      ? 'Weekly movement plan'
                      : _title.text.trim(),
                  exerciseIds: _selectedExercises.toList(),
                  scheduledDays: _selectedDays,
                );
                if (context.mounted) Navigator.pop(context);
              },
        child: const Text('Save plan'),
      ),
    ],
  );
}

class _CustomExerciseDialog extends StatefulWidget {
  const _CustomExerciseDialog({required this.onSave});

  final Future<void> Function(String, String, int) onSave;

  @override
  State<_CustomExerciseDialog> createState() => _CustomExerciseDialogState();
}

class _CustomExerciseDialogState extends State<_CustomExerciseDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _instructions = TextEditingController();
  final _duration = TextEditingController(text: '10');
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _instructions.dispose();
    _duration.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add exercise'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: _required,
          ),
          TextFormField(
            controller: _instructions,
            decoration: const InputDecoration(labelText: 'Instructions'),
            validator: _required,
          ),
          TextFormField(
            controller: _duration,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Duration',
              suffixText: 'minutes',
            ),
            validator: (value) {
              final duration = int.tryParse(value ?? '');
              return duration == null || duration < 1 || duration > 480
                  ? 'Enter 1–480 minutes.'
                  : null;
            },
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving
            ? null
            : () async {
                if (!(_form.currentState?.validate() ?? false)) return;
                final navigator = Navigator.of(context);
                setState(() => _saving = true);
                await widget.onSave(
                  _name.text.trim(),
                  _instructions.text.trim(),
                  int.parse(_duration.text),
                );
                if (mounted) navigator.pop();
              },
        child: const Text('Save'),
      ),
    ],
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required.' : null;
}
