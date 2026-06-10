import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'location_picker_state.dart';

part 'location_picker_controller.g.dart';

@riverpod
class LocationNotifier extends _$LocationNotifier {
  GoogleMapController? _mapController;

  @override
  LocationState build(Location? initialLocation) {
    ref.onDispose(() {
      _mapController?.dispose();
    });

    // Return the initial state directly — reading the `state` getter during
    // build (before it is initialised) throws in Riverpod 3.
    if (initialLocation != null) {
      return LocationState(
        origin: LatLng(initialLocation.latitude, initialLocation.longitude),
      );
    }
    return const LocationState();
  }

  void onCameraIdle(LatLng? pos) {
    if (pos != null) {
      state = state.copyWith(destination: pos, dragging: false);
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
    // The GPS calls below are async; the picker may be popped (and this
    // notifier disposed) before they resolve. Bail on each gap rather than
    // touch `ref`/`state` after disposal (would throw UnmountedRefException).
    if (!ref.mounted) return;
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

    final locationPermissionGranted = await locationRepo
        .isLocationPermissionGranted();
    if (!ref.mounted) return;
    if (!locationPermissionGranted) {
      final granted = await locationRepo.requestLocationPermission();
      if (!ref.mounted) return;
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
    if (!ref.mounted) return;
    await _mapController?.animateCamera(CameraUpdate.newLatLng(currLocation));

    if (state.isLocationNoteEnabled) {
      state = state.copyWith(isLocationNoteEnabled: false);
    }
  }
}
