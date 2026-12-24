import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/models/delivery_modifiers.dart';
import 'package:mapalus_flutter_commons/models/voucher.dart';
import 'package:mapalus_flutter_commons/shared/pricing.dart';
import 'package:mapalus_flutter_commons/shared/utils.dart';

/// The database recomputes every price and refuses an order whose total differs, so Dart and SQL must
/// agree to the rupiah. supabase/tests/06_pricing_test.sql runs the same cases.
void main() {
  final cases =
      jsonDecode(
            File('../../supabase/tests/pricing_cases.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  final modifiers = DeliveryModifiers.fromJson(
    cases['modifiers'] as Map<String, dynamic>,
  );
  double number(Object? value) => (value as num).toDouble();

  for (final c in (cases['delivery'] as List).cast<Map<String, dynamic>>()) {
    test('delivery: ${c['name']}', () {
      final from = c['from'] as List;
      final to = c['to'] as List;
      final weight = number(c['weight']);
      final distance = from[0] == 0 && from[1] == 0
          ? 0.0
          : Utils.calculateDistance(
              originLatitude: number(from[0]),
              originLongitude: number(from[1]),
              destinationLatitude: number(to[0]),
              destinationLongitude: number(to[1]),
            );
      expect(
        modifiers.chargedFee(
          distanceKm: distance,
          weightGram: weight,
          slotDiscount: number(c['discount']),
        ),
        c['fee'],
      );
    });
  }

  for (final c in (cases['vouchers'] as List).cast<Map<String, dynamic>>()) {
    test('voucher: ${c['name']}', () {
      final voucher = Voucher(
        id: '',
        code: '',
        discount: number(c['discount']),
        minimumOrder: number(c['minimum_order']),
        maximumDiscount: number(c['maximum_discount']),
      );
      expect(voucher.discountOn(number(c['subtotal'])), c['off']);
    });
  }
}
