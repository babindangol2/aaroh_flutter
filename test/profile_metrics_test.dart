import 'package:flutter_test/flutter_test.dart';
import 'package:habibi/features/profile/domain/profile_metrics.dart';

void main() {
  group('calculateBmi', () {
    test('calculates BMI from kilograms and centimeters', () {
      expect(calculateBmi(weightKg: 70, heightCm: 158), closeTo(28.04, 0.01));
    });

    test('returns null when measurements are not usable', () {
      expect(calculateBmi(weightKg: 0, heightCm: 158), isNull);
      expect(calculateBmi(weightKg: 70, heightCm: 0), isNull);
      expect(calculateBmi(weightKg: double.infinity, heightCm: 158), isNull);
    });
  });
}
