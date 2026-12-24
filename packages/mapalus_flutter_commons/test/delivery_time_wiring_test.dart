import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

DeliveryTime _slot(
  DeliveryTimeName name, {
  bool available = true,
  double discount = 0,
  int startH = 8,
  int endH = 11,
}) {
  final base = DateTime.now();
  return DeliveryTime(
    id: name.name,
    available: available,
    discount: discount,
    name: name,
    start: DateTime(base.year, base.month, base.day, startH),
    end: DateTime(base.year, base.month, base.day, endH),
  );
}

OrderDelivery _delivery(DeliveryTime slot, DateTime selectedDate) =>
    OrderDelivery(
      id: '',
      orderId: '',
      weight: 1,
      price: 0,
      distance: 0,
      status: DeliveryStatus.placed,
      selectedTime: slot,
      selectedDate: selectedDate,
      lastUpdate: DateTime.now(),
      destination: const Location(place: 'x'),
    );

void main() {
  group('DeliveryTime.nextOccurrence', () {
    test('now-slot resolves to the given instant', () {
      final from = DateTime(2026, 6, 9, 14, 30);
      expect(_slot(DeliveryTimeName.now).nextOccurrence(from), from);
    });

    test('scheduled slot still open today resolves to today at start', () {
      final from = DateTime(2026, 6, 9, 7); // before 08:00 window
      final occ = _slot(
        DeliveryTimeName.morning,
        startH: 8,
        endH: 11,
      ).nextOccurrence(from);
      expect(occ, DateTime(2026, 6, 9, 8));
    });

    test('scheduled slot whose window passed rolls to tomorrow', () {
      final from = DateTime(2026, 6, 9, 12); // after 11:00 window
      final occ = _slot(
        DeliveryTimeName.morning,
        startH: 8,
        endH: 11,
      ).nextOccurrence(from);
      expect(occ, DateTime(2026, 6, 10, 8));
    });
  });

  group('OrderDelivery labels', () {
    test('now-slot → Antar sekarang / Sekarang', () {
      final d = _delivery(_slot(DeliveryTimeName.now), DateTime.now());
      expect(d.deliveryTimeLabel, 'Antar sekarang');
      expect(d.deliveryTimeShort, 'Sekarang');
    });

    test('scheduled today → Hari ini · name · window / name', () {
      final d = _delivery(_slot(DeliveryTimeName.morning), DateTime.now());
      expect(d.deliveryTimeLabel, startsWith('Hari ini · Pagi · '));
      expect(d.deliveryTimeShort, 'Pagi');
    });

    test('scheduled tomorrow → Besok prefix', () {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final d = _delivery(_slot(DeliveryTimeName.noon), tomorrow);
      expect(d.deliveryTimeLabel, startsWith('Besok · Siang · '));
      expect(d.deliveryTimeShort, 'Besok Siang');
    });
  });
}
