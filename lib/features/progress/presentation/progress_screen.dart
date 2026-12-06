import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/widgets/dashboard_card.dart';
import '../../../core/widgets/empty_state_panel.dart';
import '../../../core/widgets/error_notice.dart';
import '../../../features/profile/presentation/profile_cubit.dart';
import '../domain/progress_photo.dart';
import '../domain/weight_entry.dart';
import 'progress_cubit.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProgressCubit, ProgressState>(
      builder: (context, state) {
        final cubit = context.read<ProgressCubit>();
        final target = context
            .watch<ProfileCubit>()
            .state
            .profile
            .targetWeightKg;
        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _addEntry(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Log weight'),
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
                      'Small, steady steps add up.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    if (state.error != null)
                      ErrorNotice(
                        message:
                            'Progress could not be updated: ${state.error}',
                        onRetry: cubit.load,
                      ),
                    if (state.isLoading && state.entries.isEmpty)
                      const LinearProgressIndicator(),
                    _GoalCard(entries: state.entries, target: target),
                    const SizedBox(height: 16),
                    _HistorySummary(entries: state.entries),
                    const SizedBox(height: 20),
                    Text(
                      'Weight history',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (state.entries.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: EmptyStatePanel(
                          icon: Icons.show_chart_rounded,
                          title: 'Your history starts here',
                          message: 'Log a weight to begin a personal progress history.',
                        ),
                      )
                    else
                      _WeightChart(entries: state.entries),
                    const SizedBox(height: 12),
                    for (final entry in state.entries.reversed.take(12))
                      _WeightEntryTile(entry: entry),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Private progress photos',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _addPhoto(context),
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: const Text('Add photo'),
                        ),
                      ],
                    ),
                    Text(
                      'Photos stay in this app’s private device storage.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (state.photos.isEmpty)
                      const Text('No progress photos added.')
                    else
                      _PhotoGrid(
                        photos: state.photos,
                        onDelete: cubit.deletePhoto,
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

  Future<void> _addEntry(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _WeightEntryDialog(
        onSave: (date, weight, waist, note) => context
            .read<ProgressCubit>()
            .add(date: date, weightKg: weight, waistCm: waist, note: note),
      ),
    );
  }

  Future<void> _addPhoto(BuildContext context) async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      imageQuality: 88,
    );
    if (image == null || !context.mounted) return;
    await context.read<ProgressCubit>().addPhoto(
      await image.readAsBytes(),
      DateTime.now(),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.entries, required this.target});

  final List<WeightEntry> entries;
  final double target;

  @override
  Widget build(BuildContext context) {
    final latest = entries.isEmpty ? null : entries.last.weightKg;
    final first = entries.isEmpty ? null : entries.first.weightKg;
    final total = first == null ? 0.0 : first - target;
    final progress = latest == null || total <= 0
        ? 0.0
        : ((first! - latest) / total).clamp(0.0, 1.0);
    final remaining = latest == null ? null : latest - target;
    return DashboardCard(
      icon: Icons.flag_outlined,
      title: 'Progress toward ${target.toStringAsFixed(1)} kg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            latest == null
                ? 'No weight entries yet'
                : '${latest.toStringAsFixed(1)} kg latest logged weight',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'Progress toward target weight',
            value: '${(progress * 100).round()} percent',
            child: LinearProgressIndicator(value: progress),
          ),
          const SizedBox(height: 8),
          Text(
            remaining == null
                ? 'Log dated weights to see your progress.'
                : remaining > 0
                ? '${remaining.toStringAsFixed(1)} kg to target'
                : 'You have reached or passed your target weight.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Progress is based on dated entries, not profile defaults.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistorySummary extends StatelessWidget {
  const _HistorySummary({required this.entries});

  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final week = _changeInPeriod(entries, now, 7);
    final month = _changeInPeriod(entries, now, 30);
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            title: '7-day change',
            value: _formatChange(week),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            title: '30-day change',
            value: _formatChange(month),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    ),
  );
}

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.entries});

  final List<WeightEntry> entries;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final values = entries.map((entry) => entry.weightKg).toList();
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final padding = ((maxY - minY) * 0.15).clamp(1.0, 5.0);
    final spots = [
      for (var index = 0; index < entries.length; index++)
        FlSpot(index.toDouble(), entries[index].weightKg),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
        child: SizedBox(
          height: 220,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: entries.length > 1 ? (entries.length - 1).toDouble() : 1,
              minY: minY - padding,
              maxY: maxY + padding,
              gridData: const FlGridData(show: true, drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: entries.length > 1,
                    interval: entries.length > 5
                        ? (entries.length / 4).ceilToDouble()
                        : 1,
                    getTitlesWidget: (value, meta) {
                      final index = value.round();
                      if (index < 0 || index >= entries.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          MaterialLocalizations.of(context)
                              .formatShortDate(entries[index].loggedAt),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: color,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: color.withValues(alpha: 0.1),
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

class _WeightEntryTile extends StatelessWidget {
  const _WeightEntryTile({required this.entry});

  final WeightEntry entry;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.monitor_weight_outlined),
      title: Text('${entry.weightKg.toStringAsFixed(1)} kg'),
      subtitle: Text(
        '${MaterialLocalizations.of(context).formatMediumDate(entry.loggedAt)}'
        '${entry.waistCm == null ? '' : ' · Waist ${entry.waistCm!.toStringAsFixed(1)} cm'}'
        '${entry.note == null || entry.note!.isEmpty ? '' : ' · ${entry.note}'}',
      ),
    ),
  );
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({required this.photos, required this.onDelete});

  final List<ProgressPhoto> photos;
  final ValueChanged<ProgressPhoto> onDelete;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: photos.length,
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 220,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
    ),
    itemBuilder: (context, index) {
      final photo = photos[index];
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(photo.privatePath),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface
                    .withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  MaterialLocalizations.of(context)
                      .formatShortDate(photo.capturedAt),
                ),
              ),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton.filledTonal(
              tooltip: 'Delete photo',
              onPressed: () => onDelete(photo),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ),
        ],
      );
    },
  );
}

class _WeightEntryDialog extends StatefulWidget {
  const _WeightEntryDialog({required this.onSave});

  final Future<void> Function(DateTime, double, double?, String?) onSave;

  @override
  State<_WeightEntryDialog> createState() => _WeightEntryDialogState();
}

class _WeightEntryDialogState extends State<_WeightEntryDialog> {
  final _form = GlobalKey<FormState>();
  final _weight = TextEditingController();
  final _waist = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    _waist.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Log measurements'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _weight,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Weight',
              suffixText: 'kg',
            ),
            validator: _validateRequiredPositive,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _waist,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Waist (optional)',
              suffixText: 'cm',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? null
                : _validateRequiredPositive(value),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          TextButton.icon(
            onPressed: () async {
              final now = DateTime.now();
              final selected = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(now.year - 10),
                lastDate: now,
              );
              if (selected != null) setState(() => _date = selected);
            },
            icon: const Icon(Icons.event_outlined),
            label: Text(
              MaterialLocalizations.of(context).formatMediumDate(_date),
            ),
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
        onPressed: _saving ? null : _submit,
        child: const Text('Save'),
      ),
    ],
  );

  String? _validateRequiredPositive(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    return number == null || !number.isFinite || number <= 0 || number > 500
        ? 'Enter a valid measurement.'
        : null;
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    await widget.onSave(
      _date,
      double.parse(_weight.text),
      _waist.text.trim().isEmpty ? null : double.parse(_waist.text),
      _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (mounted) Navigator.pop(context);
  }
}

double? _changeInPeriod(List<WeightEntry> entries, DateTime now, int days) {
  if (entries.length < 2) return null;
  final latest = entries.last;
  final cutoff = now.subtract(Duration(days: days));
  WeightEntry? previous;
  for (final entry in entries) {
    if (!entry.loggedAt.isAfter(cutoff) &&
        entry.loggedAt.isBefore(latest.loggedAt)) {
      previous = entry;
    }
  }
  return previous == null ? null : latest.weightKg - previous.weightKg;
}

String _formatChange(double? change) {
  if (change == null) return 'Not enough data';
  final prefix = change > 0 ? '+' : '';
  return '$prefix${change.toStringAsFixed(1)} kg';
}
