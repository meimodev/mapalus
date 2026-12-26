import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' show Placemark;
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

void main() {
  test('an address names each part once and skips what is missing', () {
    expect(
      readableAddress(
        const Placemark(
          thoroughfare: 'Jalan Sam Ratulangi',
          subThoroughfare: '12',
          subLocality: 'Wenang Utara',
          locality: 'Manado',
          subAdministrativeArea: 'Manado',
        ),
      ),
      'Jalan Sam Ratulangi 12, Wenang Utara, Manado',
    );
    expect(
      readableAddress(const Placemark(thoroughfare: '', locality: 'Tomohon')),
      'Tomohon',
    );
    expect(readableAddress(const Placemark()), '');
  });

  test('a point without an answer keeps its coordinates', () async {
    expect(
      await LocationRepo.instance.addressAt(1.4925, 124.8455),
      '1.4925, 124.8455',
    );
  });
}
