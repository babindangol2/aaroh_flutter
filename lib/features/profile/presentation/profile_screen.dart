import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/section_header.dart';
import '../domain/entities/user_profile.dart';
import '../domain/profile_metrics.dart';
import 'profile_cubit.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _targetWeightController;

  late DietaryPreference _dietaryPreference;
  Sex? _sex;
  ActivityLevel? _activityLevel;
  DateTime? _targetDate;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileCubit>().state.profile;
    _nameController = TextEditingController(text: profile.displayName);
    _ageController = TextEditingController(text: profile.age.toString());
    _weightController = TextEditingController(
      text: _formatNumber(profile.currentWeightKg),
    );
    _heightController = TextEditingController(
      text: _formatNumber(profile.heightCm),
    );
    _targetWeightController = TextEditingController(
      text: _formatNumber(profile.targetWeightKg),
    );
    _dietaryPreference = profile.dietaryPreference;
    _sex = profile.sex;
    _activityLevel = profile.activityLevel;
    _targetDate = profile.targetDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileCubit>().state.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile and goals')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Build a plan around you',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'These details help FitTrack personalize your goals. '
                        'You can change them whenever you need.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const SectionHeader(
                        title: 'Your details',
                        subtitle: 'Only your display name is optional.',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const ValueKey('profile-name'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          hintText: 'What should we call you?',
                        ),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final fieldWidth = constraints.maxWidth >= 600
                              ? (constraints.maxWidth - 24) / 3
                              : constraints.maxWidth;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              SizedBox(
                                width: fieldWidth,
                                child: TextFormField(
                                  key: const ValueKey('profile-age'),
                                  controller: _ageController,
                                  keyboardType: TextInputType.number,
                                  validator: _validateAge,
                                  decoration: const InputDecoration(
                                    labelText: 'Age',
                                    suffixText: 'years',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: fieldWidth,
                                child: TextFormField(
                                  key: const ValueKey('profile-weight'),
                                  controller: _weightController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: _validatePositiveNumber,
                                  decoration: const InputDecoration(
                                    labelText: 'Current weight',
                                    suffixText: 'kg',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: fieldWidth,
                                child: TextFormField(
                                  key: const ValueKey('profile-height'),
                                  controller: _heightController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: _validatePositiveNumber,
                                  decoration: const InputDecoration(
                                    labelText: 'Height',
                                    suffixText: 'cm',
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 28),
                      const SectionHeader(
                        title: 'Your goal',
                        subtitle: 'Choose a target that feels right for you.',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const ValueKey('profile-target-weight'),
                        controller: _targetWeightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: _validatePositiveNumber,
                        decoration: const InputDecoration(
                          labelText: 'Target weight',
                          suffixText: 'kg',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _targetDateField(context),
                      const SizedBox(height: 28),
                      const SectionHeader(
                        title: 'Preferences',
                        subtitle:
                            'Optional details for future recommendations.',
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<DietaryPreference>(
                        key: ValueKey(_dietaryPreference),
                        initialValue: _dietaryPreference,
                        decoration: const InputDecoration(
                          labelText: 'Dietary preference',
                        ),
                        items: DietaryPreference.values
                            .map(
                              (preference) => DropdownMenuItem(
                                value: preference,
                                child: Text(preference.label),
                              ),
                            )
                            .toList(),
                        onChanged: (preference) {
                          if (preference != null) {
                            setState(() => _dietaryPreference = preference);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<Sex>(
                        key: ValueKey(_sex),
                        initialValue: _sex,
                        decoration: const InputDecoration(
                          labelText: 'Sex (optional)',
                          helperText: 'Only used for an estimate when enough details are available.',
                        ),
                        hint: const Text('Not provided'),
                        items: Sex.values
                            .map(
                              (sex) => DropdownMenuItem(
                                value: sex,
                                child: Text(sex.label),
                              ),
                            )
                            .toList(),
                        onChanged: (sex) => setState(() => _sex = sex),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<ActivityLevel>(
                        key: ValueKey(_activityLevel),
                        initialValue: _activityLevel,
                        decoration: InputDecoration(
                          labelText: 'Activity level (optional)',
                          hintText: 'Not provided',
                          suffixIcon: _activityLevel == null
                              ? null
                              : IconButton(
                                  tooltip: 'Clear activity level',
                                  onPressed: () =>
                                      setState(() => _activityLevel = null),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                        hint: const Text('Not provided'),
                        items: ActivityLevel.values
                            .map(
                              (level) => DropdownMenuItem(
                                value: level,
                                child: Text(level.label),
                              ),
                            )
                            .toList(),
                        onChanged: (level) =>
                            setState(() => _activityLevel = level),
                      ),
                      const SizedBox(height: 24),
                      _BmiInformation(profile: profile),
                      const SizedBox(height: 12),
                      Text(
                        'A target date is optional. FitTrack supports gradual '
                        'progress and does not promise a specific amount of '
                        'weight loss by a fixed deadline.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saveProfile,
                  child: const Text('Save profile'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _targetDateField(BuildContext context) {
    final label = _targetDate == null
        ? 'No target date set'
        : MaterialLocalizations.of(context).formatMediumDate(_targetDate!);

    return OutlinedButton.icon(
      onPressed: _selectTargetDate,
      icon: const Icon(Icons.event_outlined),
      label: Text('Target date · $label'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }

  Future<void> _selectTargetDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _targetDate != null && !_targetDate!.isBefore(today)
          ? _targetDate!
          : today.add(const Duration(days: 180)),
      firstDate: today,
      lastDate: DateTime(today.year + 10, today.month, today.day),
    );
    if (selectedDate != null && mounted) {
      setState(() => _targetDate = selectedDate);
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final profile = UserProfile(
      displayName: _nameController.text.trim(),
      age: int.parse(_ageController.text.trim()),
      currentWeightKg: double.parse(_weightController.text.trim()),
      heightCm: double.parse(_heightController.text.trim()),
      targetWeightKg: double.parse(_targetWeightController.text.trim()),
      dietaryPreference: _dietaryPreference,
      sex: _sex,
      activityLevel: _activityLevel,
      targetDate: _targetDate,
    );
    final cubit = context.read<ProfileCubit>();
    await cubit.saveProfile(profile);
    if (!mounted) return;
    if (cubit.state.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile could not be saved. Try again.')),
      );
      return;
    }

    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  String? _validateAge(String? value) {
    final age = int.tryParse(value?.trim() ?? '');
    if (age == null || age < 1 || age > 120) {
      return 'Enter an age from 1 to 120.';
    }
    return null;
  }

  String? _validatePositiveNumber(String? value) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null || !number.isFinite || number <= 0) {
      return 'Enter a number greater than zero.';
    }
    return null;
  }
}

class _BmiInformation extends StatelessWidget {
  const _BmiInformation({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final bmi = calculateBmi(
      weightKg: profile.currentWeightKg,
      heightCm: profile.heightCm,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bmi == null
                        ? 'BMI unavailable'
                        : 'BMI · ${bmi.toStringAsFixed(1)}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'BMI is an informational screening measure, not a '
                    'diagnosis. It is not a substitute for medical advice.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';
