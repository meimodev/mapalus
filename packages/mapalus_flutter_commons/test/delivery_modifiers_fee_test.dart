import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/models/delivery_modifiers.dart';

void main() {
  // distancePrice per 1km bucket, weightPrice per 1kg bucket.
  const modifiers = DeliveryModifiers(
    distancePrice: 2000,
    distanceUnit: 1,
    weightPrice: 1000,
    weightUnit: 1,
  );

  group('DeliveryModifiers.feeFor', () {
    test('distance buckets × price + weight (kg) buckets × price', () {
      // 3km → 3 buckets × 2000 = 6000; 2500g → 3kg buckets × 1000 = 3000.
      final fee = modifiers.feeFor(distanceKm: 3, weightGram: 2500);
      expect(fee, 6000 + 3000);
    });

    test('zero weight contributes no weight fee', () {
      final fee = modifiers.feeFor(distanceKm: 2, weightGram: 0);
      expect(fee, 4000);
    });

    test('matches the legacy two-line formula exactly', () {
      const distance = 5.0;
      const weightGram = 1200.0;
      final expected =
          distance.ceil() * modifiers.distancePrice +
          (weightGram / 1000).ceil() * modifiers.weightPrice;
      expect(
        modifiers.feeFor(distanceKm: distance, weightGram: weightGram),
        expected,
      );
    });
  });
}
