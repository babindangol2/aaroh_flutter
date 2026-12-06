class ProgressPhoto {
  const ProgressPhoto({
    required this.id,
    required this.capturedAt,
    required this.privatePath,
  });

  final int id;
  final DateTime capturedAt;
  final String privatePath;
}
