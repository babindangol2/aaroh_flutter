import 'package:flutter/material.dart';

import '../../core/widgets/empty_state_panel.dart';

class PrimaryDestination {
  const PrimaryDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.description,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String description;
}

const primaryDestinations = [
  PrimaryDestination(
    path: '/home',
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    description: 'Your daily overview will appear here after setup.',
  ),
  PrimaryDestination(
    path: '/routine',
    label: 'Routine',
    icon: Icons.calendar_today_outlined,
    selectedIcon: Icons.calendar_today_rounded,
    description: 'Plan a daily routine that fits your life.',
  ),
  PrimaryDestination(
    path: '/meals',
    label: 'Meals',
    icon: Icons.restaurant_menu_outlined,
    selectedIcon: Icons.restaurant_menu_rounded,
    description: 'Plan meals and keep track of what you eat.',
  ),
  PrimaryDestination(
    path: '/workouts',
    label: 'Workouts',
    icon: Icons.fitness_center_outlined,
    selectedIcon: Icons.fitness_center_rounded,
    description: 'Build a sustainable movement plan at your pace.',
  ),
  PrimaryDestination(
    path: '/progress',
    label: 'Progress',
    icon: Icons.show_chart_outlined,
    selectedIcon: Icons.show_chart_rounded,
    description: 'Your progress will be shown once you start logging.',
  ),
];

class DestinationLanding extends StatelessWidget {
  const DestinationLanding({required this.destination, super.key});

  final PrimaryDestination destination;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: EmptyStatePanel(
            icon: destination.selectedIcon,
            title: destination.label == 'Home'
                ? 'Welcome to FitTrack'
                : 'Start with ${destination.label.toLowerCase()}',
            message: destination.description,
          ),
        ),
      ),
    );
  }
}
