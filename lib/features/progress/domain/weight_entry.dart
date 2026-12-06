class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.loggedAt,
    required this.weightKg,
    this.waistCm,
    this.note,
  });

  final int id;
  final DateTime loggedAt;
  final double weightKg;
  final double? waistCm;
  final String? note;
}
