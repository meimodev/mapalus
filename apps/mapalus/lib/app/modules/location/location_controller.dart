import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mapalus/app/modules/location/location_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'location_controller.g.dart';

@riverpod
class LocationNotifier extends _$LocationNotifier {
  GoogleMapController? _mapController;

  @override
  LocationState build(Location? initialLocation) {
    if (initialLocation != null) {
      state = state.copyWith(
        origin: LatLng(initialLocation.latitude, initialLocation.longitude),
      );
    }

    ref.onDispose(() {
      _mapController?.dispose();
    });

    return state;
  }

  void onCameraIdle(LatLng? pos) {
    if (pos != null) {
      state = state.copyWith(
        destination: pos,
        dragging: false,
      );
      return;
    }
    state = state.copyWith(dragging: true);
  }

  void onMapCreated(GoogleMapController controller) async {
    _mapController = controller;
    state = state.copyWith(loading: false);
    initLocation();
  }

  void initLocation() async {
    final locationRepo = LocationRepo.instance;

    final locationEnabled = await locationRepo.isLocationServicesEnabled();
    if (!locationEnabled) {
      state = state.copyWith(isLocationNoteEnabled: true);
      if (state.origin == null) {
        await _mapController?.animateCamera(
          CameraUpdate.newLatLng(
            LatLng(
              state.fallbackLocation.latitude,
              state.fallbackLocation.longitude,
            ),
          ),
        );
      }
      return;
    }

    final locationPermissionGranted =
        await locationRepo.isLocationPermissionGranted();
    if (!locationPermissionGranted) {
      final granted = await locationRepo.requestLocationPermission();
      if (!granted) return;
      initLocation();
      return;
    }

    if (state.origin != null) {
      await _mapController?.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(state.origin!.latitude, state.origin!.longitude),
        ),
      );
      return;
    }

    final currLocation = LatLng(
      await locationRepo.getDeviceLatitude(),
      await locationRepo.getDeviceLongitude(),
    );
    await _mapController?.animateCamera(CameraUpdate.newLatLng(currLocation));

    if (state.isLocationNoteEnabled) {
      state = state.copyWith(isLocationNoteEnabled: false);
    }
  }
}
