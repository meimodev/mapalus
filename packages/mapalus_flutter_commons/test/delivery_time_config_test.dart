import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

void main() {
  final sampleJson = <String, dynamic>{
    'operating_hours': {'open': '08:00', 'close': '19:00'},
    'slots': {
      'now': {'enabled': true, 'discount': 0},
      'morning': {
        'enabled': true,
        'discount': 0.10,
        'start': '08:00',
        'end': '11:00',
      },
      'noon': {
        'enabled': false,
        'discount': 0,
        'start': '11:00',
        'end': '15:00',
      },
      'afternoon': {
        'enabled': true,
        'discount': 0.05,
        'start': '15:00',
        'end': '19:00',
      },
    },
  };

  group('DeliveryTimeConfig.fromJson → toDeliveryTimes', () {
    test('expands four slots in canonical order', () {
      final times = DeliveryTimeConfig.fromJson(sampleJson).toDeliveryTimes();
      expect(times.map((t) => t.name), [
        DeliveryTimeName.now,
        DeliveryTimeName.morning,
        DeliveryTimeName.noon,
        DeliveryTimeName.afternoon,
      ]);
    });

    test('now slot is open during operating hours, closed outside', () {
      final cfg = DeliveryTimeConfig.fromJson(sampleJson);
      final at10 = cfg.toDeliveryTimes(DateTime(2026, 6, 9, 10));
      final at21 = cfg.toDeliveryTimes(DateTime(2026, 6, 9, 21));
      expect(at10.firstWhere((t) => t.isNow).available, isTrue);
      expect(at21.firstWhere((t) => t.isNow).available, isFalse);
    });

    test('now slot window borrows the operating-hours band', () {
      final now = DeliveryTimeConfig.fromJson(
        sampleJson,
      ).toDeliveryTimes(DateTime(2026, 6, 9, 10)).firstWhere((t) => t.isNow);
      expect(now.start.hour, 8);
      expect(now.end.hour, 19);
    });

    test('disabled (non-aktif) scheduled slot is never available', () {
      final noon = DeliveryTimeConfig.fromJson(
        sampleJson,
      ).toDeliveryTimes(DateTime(2026, 6, 9, 12)).firstWhere(
            (t) => t.name == DeliveryTimeName.noon,
          );
      expect(noon.available, isFalse);
    });

    test('enabled scheduled slot stays available regardless of clock', () {
      final cfg = DeliveryTimeConfig.fromJson(sampleJson);
      final morningEarly = cfg
          .toDeliveryTimes(DateTime(2026, 6, 9, 6))
          .firstWhere((t) => t.name == DeliveryTimeName.morning);
      final morningLate = cfg
          .toDeliveryTimes(DateTime(2026, 6, 9, 22))
          .firstWhere((t) => t.name == DeliveryTimeName.morning);
      expect(morningEarly.available, isTrue);
      expect(morningLate.available, isTrue);
    });

    test('discount and window parse correctly', () {
      final morning = DeliveryTimeConfig.fromJson(
        sampleJson,
      ).toDeliveryTimes().firstWhere(
            (t) => t.name == DeliveryTimeName.morning,
          );
      expect(morning.discount, 0.10);
      expect(morning.window, '08:00–11:00');
    });
  });

  group('DeliveryTimeConfig.fallback', () {
    test('yields four enabled slots so tabs are never dead', () {
      final times = DeliveryTimeConfig.fallback().toDeliveryTimes(
        DateTime(2026, 6, 9, 10),
      );
      expect(times.length, 4);
      expect(times.firstWhere((t) => t.isNow).available, isTrue);
      expect(
        times.where((t) => !t.isNow).every((t) => t.available),
        isTrue,
      );
    });

    test('unknown slot keys are ignored', () {
      final cfg = DeliveryTimeConfig.fromJson({
        'operating_hours': {'open': '08:00', 'close': '19:00'},
        'slots': {
          'now': {'enabled': true, 'discount': 0},
          'midnight': {'enabled': true, 'discount': 0},
        },
      });
      expect(cfg.slots.map((s) => s.name), [DeliveryTimeName.now]);
    });
  });
}
