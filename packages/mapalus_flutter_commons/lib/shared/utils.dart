import 'dart:async';
import 'dart:math';

class Utils {
  ///[INFO] Result in Kilometer
  static double calculateDistance({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
  }) {
    double lat1 = originLatitude;
    double lat2 = destinationLatitude;

    final double lon1 = originLongitude;
    final double lon2 = destinationLongitude;

    final earthRadius = 6372.8; // in KiloMeters
    final double dLat = (lat2 - lat1) * pi / 180;
    final double dLon = (lon2 - lon1) * pi / 180;
    lat1 = lat1 * pi / 180;
    lat2 = lat2 * pi / 180;
    final double a =
        pow(sin(dLat / 2), 2) + pow(sin(dLon / 2), 2) * cos(lat1) * cos(lat2);
    final double c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  /// "850 m" under a kilometre, "1.2 km" from there.
  static String formatDistance(double km) {
    final meters = (km * 100).round() * 10;
    return meters < 1000 ? '$meters m' : '${km.toStringAsFixed(1)} km';
  }

  static double roundDouble(double value, int places) {
    final num mod = pow(10.0, places);
    return ((value * mod).round().toDouble() / mod);
  }
}

class Debounce {
  Duration delay;
  Timer? _timer;

  Debounce(this.delay);

  void call(void Function() callback) {
    _timer?.cancel();
    _timer = Timer(delay, callback);
  }

  void dispose() {
    _timer?.cancel();
  }
}
