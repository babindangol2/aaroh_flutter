class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.instructions,
    required this.durationMinutes,
    required this.sets,
    required this.repetitions,
    required this.restSeconds,
  });

  final int id;
  final String name;
  final String category;
  final String instructions;
  final int durationMinutes;
  final int? sets;
  final int? repetitions;
  final int restSeconds;
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.title,
    required this.completedAt,
    required this.durationMinutes,
    this.note,
  });

  final int id;
  final String title;
  final DateTime completedAt;
  final int durationMinutes;
  final String? note;
}

class WorkoutPlan {
  const WorkoutPlan({
    required this.id,
    required this.title,
    required this.exerciseIds,
    required this.scheduledDays,
  });

  final int id;
  final String title;
  final List<int> exerciseIds;
  final Set<int> scheduledDays;
}
