import 'dart:async';
import 'dart:ui' show Locale;

import 'package:geocoding/geocoding.dart' show Geocoding, Placemark;

import '../mapalus_flutter_commons.dart';

/// "Jalan Sam Ratulangi 12, Wenang Utara, Manado". Empty when the phone knows none of it.
String readableAddress(Placemark at) => {
  [at.thoroughfare, at.subThoroughfare].nonNulls.join(' ').trim(),
  at.subLocality?.trim(),
  at.locality?.trim(),
  at.subAdministrativeArea?.trim(),
}.nonNulls.where((part) => part.isNotEmpty).join(', ');

abstract class LocationRepoContract {
  Future<double> getDeviceLongitude();

  Future<double> getDeviceLatitude();

  Future<bool> isLocationServicesEnabled();

  Future<bool> isLocationPermissionGranted();

  Future<bool> requestLocationPermission();
}

class LocationRepo extends LocationRepoContract {
  static LocationRepo? _instance;

  static LocationRepo get instance => _instance ??= LocationRepo._();

  LocationRepo._();

  Position? position;

  Future<void> _initLocation() async {
    if (position == null) await readPosition();
  }

  /// Where the phone is now. Asks for permission first; throws without it.
  Future<Position> readPosition() async {
    final hasPermission = await isLocationPermissionGranted();
    if (!hasPermission) {
      await requestLocationPermission();
    }
    final isEnabled = await isLocationServicesEnabled();
    if (!isEnabled) {
      throw Exception('Location services are disabled');
    }
    return position = await Geolocator.getCurrentPosition();
  }

  @override
  Future<double> getDeviceLatitude() async {
    await _initLocation();
    return position!.latitude;
  }

  @override
  Future<double> getDeviceLongitude() async {
    await _initLocation();
    return position!.longitude;
  }

  /// The address of a point, from the phone's own maps service. Its coordinates when that
  /// has no answer, such as offline.
  Future<String> addressAt(double latitude, double longitude) async {
    var address = '';
    try {
      final found = await Geocoding(locale: const Locale('id', 'ID'))
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 5));
      if (found.isNotEmpty) address = readableAddress(found.first);
    } catch (_) {
      // An order needs the point; its address is only for reading.
    }
    return address.isNotEmpty
        ? address
        : '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }

  @override
  Future<bool> isLocationPermissionGranted() async {
    LocationPermission permission;
    permission = await Geolocator.checkPermission();

    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  @override
  Future<bool> isLocationServicesEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<bool>? _asking;

  /// The phone refuses a second question while the first is open, so both wait for one answer.
  @override
  Future<bool> requestLocationPermission() =>
      _asking ??= _askPermission().whenComplete(() => _asking = null);

  Future<bool> _askPermission() async {
    final granted = await Geolocator.requestPermission();
    return granted == LocationPermission.whileInUse ||
        granted == LocationPermission.always;
  }
}
