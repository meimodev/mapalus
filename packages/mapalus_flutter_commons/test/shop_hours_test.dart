import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/models/delivery_time.dart';
import 'package:mapalus_flutter_commons/models/partner.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';

DateTime _manado(String time) => DateTime.parse('$time:00+08:00');

/// The database refuses an order while a shop is closed, so Dart and SQL must agree on when that is.
/// supabase/tests/11_shop_hours_test.sql runs the same cases.
void main() {
  final doc =
      jsonDecode(
            File(
              '../../supabase/tests/shop_hours_cases.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  Partner shop(String name) => Partner.fromJson({
    'id': name,
    'name': name,
    ...(doc['shops'] as Map<String, dynamic>)[name] as Map<String, dynamic>,
  });

  for (final c in (doc['cases'] as List).cast<Map<String, dynamic>>()) {
    test('${c['shop']} at ${c['at']}', () {
      expect(
        shop(c['shop'] as String).isOpenAt(_manado(c['at'] as String)),
        c['open'],
      );
    });
  }

  for (final c in (doc['slots'] as List).cast<Map<String, dynamic>>()) {
    test('slot: $c', () {
      var it = shop(c['shop'] as String);
      if (c['closed_until'] case final String until) {
        it = it.copyWith(openOverride: false, overrideUntil: _manado(until));
      }
      expect(
        it.isOpenBetween(
          _manado(c['from'] as String),
          _manado(c['to'] as String),
        ),
        c['open'],
      );
    });
  }

  test('an order for later is taken while closed, one for now is not', () {
    // The slots are in the time of the phone, so this holds in any time zone.
    final now = DateTime(2026, 12, 28, 12);
    DeliveryTime slot(DeliveryTimeName name, {bool available = true}) =>
        DeliveryTime(
          id: name.name,
          name: name,
          available: available,
          discount: 0,
          start: DateTime(2026, 12, 28, 15),
          end: DateTime(2026, 12, 28, 19),
        );
    final closed = shop('none').copyWith(
      openOverride: false,
      overrideUntil: now.add(const Duration(hours: 4)),
    );
    expect(closed.takesOrderFor(slot(DeliveryTimeName.now), now), isFalse);
    expect(closed.takesOrderFor(slot(DeliveryTimeName.noon), now), isTrue);
    expect(
      closed.takesOrderFor(slot(DeliveryTimeName.noon, available: false), now),
      isFalse,
    );
    expect(
      closed
          .copyWith(overrideUntil: null)
          .takesOrderFor(slot(DeliveryTimeName.noon), now),
      isFalse,
    );
    expect(shop('none').takesOrderFor(slot(DeliveryTimeName.now), now), isTrue);
  });

  test('says when that changes', () {
    String at(String name, String time) => shop(name).openStatus(_manado(time));
    expect(at('daily', '2026-12-28T12:00'), 'Buka · tutup 21:00');
    expect(at('daily', '2026-12-28T07:00'), 'Tutup · buka 08:00');
    expect(at('daily', '2026-12-28T22:00'), 'Tutup · buka besok 08:00');
    expect(at('daily', '2026-12-26T16:00'), 'Tutup · buka Senin 08:00');
    expect(at('night', '2026-12-27T01:00'), 'Buka · tutup 02:00');
    expect(at('all day', '2026-12-28T12:00'), 'Buka');
    expect(at('none', '2026-12-28T12:00'), 'Buka');
    expect(at('never', '2026-12-28T12:00'), 'Tutup');
  });

  test('what the shop chose by hand wins until its time is up', () {
    final now = _manado('2026-12-28T12:00');
    final closed = shop(
      'daily',
    ).copyWith(openOverride: false, overrideUntil: _manado('2026-12-29T08:00'));
    expect(closed.isOpenAt(now), isFalse);
    expect(closed.openStatus(now), 'Tutup · buka besok 08:00');
    expect(closed.isOpenAt(_manado('2026-12-29T08:00')), isTrue);
    expect(
      closed.copyWith(dayHours: {2: null}).openStatus(now),
      'Tutup · buka Rabu 08:00',
    );
    final opened = shop('never').copyWith(openOverride: true);
    expect(opened.isOpenAt(now), isTrue);
    expect(opened.openStatus(now), 'Buka');
    expect(opened.copyWith(isActive: false).isOpenAt(now), isFalse);
  });

  test('the hours of each day, as text and as saved', () {
    final daily = shop('daily');
    expect(
      [daily.hoursOn(1), daily.hoursOn(6), daily.hoursOn(7)],
      ['08:00 – 21:00', '09:00 – 15:00', 'Tutup'],
    );
    expect(shop('all day').hoursOn(1), 'Buka 24 jam');
    expect(daily.openPartsOn(6), [(from: 9, to: 15)]);
    expect(daily.openPartsOn(7), isEmpty);
    expect(shop('none').openPartsOn(1), [(from: 0, to: 24)]);
    final late = daily.copyWith(
      openHour: '18:30',
      closeHour: '02:00',
      dayHours: {2: null},
    );
    expect(late.openPartsOn(1), [(from: 0, to: 2), (from: 18.5, to: 24)]);
    expect(late.openPartsOn(2), [(from: 0, to: 2)]);
    expect(late.openPartsOn(3), [(from: 18.5, to: 24)]);
    expect(shop('none').hasHours, isFalse);
    expect(jsonDecode(jsonEncode(daily.toJson()))['day_hours'], {
      '6': {'open': '09:00', 'close': '15:00'},
      '7': null,
    });
  });
}
