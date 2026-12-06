import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/dashboard_card.dart';
import '../../../core/widgets/empty_state_panel.dart';
import '../../../core/widgets/error_notice.dart';
import '../../../features/meals/domain/meal_item.dart';
import 'meals_cubit.dart';

class MealsScreen extends StatelessWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MealsCubit, MealsState>(
      builder: (context, state) {
        final cubit = context.read<MealsCubit>();
        final today = DateTime.now();
        final isToday = _sameDay(today, state.date);
        final consumedLogs = state.logs.where((entry) => entry.isConsumed);
        final plannedLogs = state.logs.where((entry) => !entry.isConsumed);

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCustomMealDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Custom meal'),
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
                      'Plan nourishing meals, one day at a time.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    _WeekSelector(
                      date: state.date,
                      onSelected: (date) => cubit.load(date: date),
                    ),
                    const SizedBox(height: 16),
                    if (state.error != null)
                      ErrorNotice(
                        message:
                            'Meal data could not be updated: ${state.error}',
                        onRetry: cubit.load,
                      ),
                    _NutritionSummary(
                      calories: state.calories,
                      protein: state.proteinGrams,
                      isToday: isToday,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Planned for ${MaterialLocalizations.of(context).formatShortDate(state.date)}',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              _showShoppingList(context, plannedLogs.toList()),
                          icon: const Icon(Icons.shopping_basket_outlined),
                          label: const Text('Shopping list'),
                        ),
                      ],
                    ),
                    if (state.isLoading && state.meals.isEmpty)
                      const LinearProgressIndicator(),
                    if (plannedLogs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: EmptyStatePanel(
                          icon: Icons.restaurant_menu_outlined,
                          title: 'No meals planned',
                          message: 'Add a meal below to plan this day.',
                        ),
                      )
                    else
                      for (final entry in plannedLogs)
                        _MealLogTile(
                          title: entry.meal.title,
                          subtitle: _mealDetail(entry.meal, entry.servings),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Edit portion',
                                onPressed: () => _editPortion(context, entry),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Mark as eaten',
                                onPressed: () =>
                                    cubit.markConsumed(entry.id, true),
                                icon: const Icon(
                                  Icons.check_circle_outline_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                    const SizedBox(height: 16),
                    Text(
                      'Add a meal',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (state.meals.isEmpty && !state.isLoading)
                      const Text('No meal suggestions are available yet.'),
                    for (final type in MealType.values)
                      _MealTypeSection(
                        type: type,
                        meals: state.meals
                            .where((meal) => meal.type == type)
                            .toList(),
                        onAdd: (meal) => _addMeal(context, meal, state.date),
                      ),
                    if (isToday && consumedLogs.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Logged today',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      for (final entry in consumedLogs)
                        _MealLogTile(
                          title: entry.meal.title,
                          subtitle: _mealDetail(entry.meal, entry.servings),
                          trailing: Icon(
                            Icons.check_circle_rounded,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Nutrition values are estimates, not medically precise. '
                      'Portion sizes and recipes change the actual values.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  Future<void> _addMeal(
    BuildContext context,
    MealItem meal,
    DateTime date,
  ) async {
    final controller = TextEditingController(text: '1');
    final servings = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add ${meal.title}'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Portions',
            helperText: meal.food?.servingDescription ?? 'Serving size',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.trim());
              if (amount != null && amount > 0 && amount <= 20) {
                Navigator.pop(context, amount);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (servings != null && context.mounted) {
      await context.read<MealsCubit>().log(meal.id, servings, date: date);
    }
  }

  Future<void> _editPortion(BuildContext context, MealLog entry) async {
    final controller = TextEditingController(
      text: entry.servings == entry.servings.roundToDouble()
          ? entry.servings.toStringAsFixed(0)
          : entry.servings.toStringAsFixed(1),
    );
    final servings = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit portion'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Portions',
            helperText: entry.meal.food?.servingDescription ?? 'Serving size',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.trim());
              if (amount != null &&
                  amount.isFinite &&
                  amount > 0 &&
                  amount <= 20) {
                Navigator.pop(context, amount);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (servings != null && context.mounted) {
      await context.read<MealsCubit>().updateServings(entry.id, servings);
    }
  }

  Future<void> _showCustomMealDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _CustomMealDialog(
        onSave: (title, type, serving, calories, protein) =>
            context.read<MealsCubit>().addCustom(
              title: title,
              type: type,
              servingDescription: serving,
              calories: calories,
              proteinGrams: protein,
            ),
      ),
    );
  }

  Future<void> _showShoppingList(
    BuildContext context,
    List<MealLog> planned,
  ) async {
    final ingredients = <String, double>{};
    for (final entry in planned) {
      final item = entry.meal.food?.name ?? entry.meal.title;
      ingredients.update(
        item,
        (value) => value + entry.servings,
        ifAbsent: () => entry.servings,
      );
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Shopping list'),
        content: ingredients.isEmpty
            ? const Text('Plan meals first to build your shopping list.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in ingredients.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '• ${entry.key} · ${entry.value == entry.value.roundToDouble() ? entry.value.toStringAsFixed(0) : entry.value.toStringAsFixed(1)} serving(s)',
                      ),
                    ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class _WeekSelector extends StatelessWidget {
  const _WeekSelector({required this.date, required this.onSelected});

  final DateTime date;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final monday = DateTime(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: date.weekday - 1));
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous week',
          onPressed: () => onSelected(monday.subtract(const Duration(days: 7))),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < 7; index++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Column(
                        children: [
                          Text(['M', 'T', 'W', 'T', 'F', 'S', 'S'][index]),
                          Text('${monday.add(Duration(days: index)).day}'),
                        ],
                      ),
                      selected: _sameDay(
                        date,
                        monday.add(Duration(days: index)),
                      ),
                      onSelected: (_) =>
                          onSelected(monday.add(Duration(days: index))),
                    ),
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next week',
          onPressed: () => onSelected(monday.add(const Duration(days: 7))),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _NutritionSummary extends StatelessWidget {
  const _NutritionSummary({
    required this.calories,
    required this.protein,
    required this.isToday,
  });

  final double calories;
  final double protein;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      icon: Icons.insights_outlined,
      title: isToday ? 'Consumed today' : 'Planned for this day',
      child: Row(
        children: [
          Expanded(
            child: _NutritionValue(
              label: 'Calories · estimate',
              value: isToday ? '${calories.round()} kcal' : '—',
            ),
          ),
          Expanded(
            child: _NutritionValue(
              label: 'Protein · estimate',
              value: isToday ? '${protein.round()} g' : '—',
            ),
          ),
        ],
      ),
    );
  }
}

class _NutritionValue extends StatelessWidget {
  const _NutritionValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      Text(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}

class _MealTypeSection extends StatelessWidget {
  const _MealTypeSection({
    required this.type,
    required this.meals,
    required this.onAdd,
  });

  final MealType type;
  final List<MealItem> meals;
  final ValueChanged<MealItem> onAdd;

  @override
  Widget build(BuildContext context) {
    if (meals.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(
            type.label,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (final meal in meals)
          Card(
            child: ListTile(
              title: Text(meal.title),
              subtitle: Text(_mealDetail(meal, 1)),
              trailing: IconButton(
                tooltip: 'Add meal to selected day',
                onPressed: () => onAdd(meal),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ),
          ),
      ],
    );
  }
}

class _MealLogTile extends StatelessWidget {
  const _MealLogTile({
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing,
    ),
  );
}

class _CustomMealDialog extends StatefulWidget {
  const _CustomMealDialog({required this.onSave});

  final Future<void> Function(
    String title,
    MealType type,
    String serving,
    double calories,
    double protein,
  )
  onSave;

  @override
  State<_CustomMealDialog> createState() => _CustomMealDialogState();
}

class _CustomMealDialogState extends State<_CustomMealDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _serving = TextEditingController(text: '1 serving');
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  MealType _type = MealType.snack;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _serving.dispose();
    _calories.dispose();
    _protein.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create a meal'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Meal name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a meal name.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<MealType>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Meal type'),
                items: MealType.values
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
                controller: _serving,
                decoration: const InputDecoration(
                  labelText: 'Portion description',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a portion description.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _calories,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Estimated calories',
                  suffixText: 'kcal',
                ),
                validator: _validateNutrition,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _protein,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Estimated protein',
                  suffixText: 'g',
                ),
                validator: _validateNutrition,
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

  String? _validateNutrition(String? value) {
    final parsed = double.tryParse(value ?? '');
    return parsed == null || !parsed.isFinite || parsed < 0 || parsed > 10000
        ? 'Enter a valid estimate.'
        : null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    await widget.onSave(
      _title.text.trim(),
      _type,
      _serving.text.trim(),
      double.parse(_calories.text),
      double.parse(_protein.text),
    );
    if (mounted) Navigator.pop(context);
  }
}

String _mealDetail(MealItem meal, double servings) {
  final food = meal.food;
  if (food == null) return 'Nutrition estimate unavailable';
  final calories = (food.calories * servings).round();
  final protein = (food.proteinGrams * servings).round();
  final servingText = servings == servings.roundToDouble()
      ? servings.toStringAsFixed(0)
      : servings.toStringAsFixed(1);
  return '$servingText × ${food.servingDescription} · ~$calories kcal · ~$protein g protein'
      '${food.nutritionVerified ? '' : ' · estimated'}';
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
