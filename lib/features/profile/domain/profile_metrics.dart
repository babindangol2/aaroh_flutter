double? calculateBmi({required double weightKg, required double heightCm}) {
  if (!weightKg.isFinite ||
      !heightCm.isFinite ||
      weightKg <= 0 ||
      heightCm <= 0) {
    return null;
  }

  final heightM = heightCm / 100;
  return weightKg / (heightM * heightM);
}
