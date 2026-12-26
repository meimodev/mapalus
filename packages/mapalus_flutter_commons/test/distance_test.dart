import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

void main() {
  test('metres under a kilometre, kilometres from there', () {
    expect(Utils.formatDistance(0.004), '0 m');
    expect(Utils.formatDistance(0.847), '850 m');
    expect(Utils.formatDistance(0.994), '990 m');
    expect(Utils.formatDistance(0.996), '1.0 km');
    expect(Utils.formatDistance(12.34), '12.3 km');
  });

  test('a shop whose point was never set has no distance', () {
    const me = Location(latitude: 1.475, longitude: 124.84, place: '');
    const shop = Partner(id: 'a', name: 'A');
    expect(shop.distanceKmTo(me), isNull);
    expect(
      shop.copyWith(location: const Location(place: '')).distanceKmTo(me),
      isNull,
    );
    expect(shop.copyWith(location: me).distanceKmTo(me), 0);
  });
}
