class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.unit,
    required this.target,
    required this.completed,
  });

  final int id;
  final String title;
  final String unit;
  final double? target;
  final bool completed;
}
