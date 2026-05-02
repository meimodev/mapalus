import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'location_state.freezed.dart';

@freezed
abstract class LocationState with _$LocationState {
  const factory LocationState({
    @Default(false) bool isLocationNoteEnabled,
    @Default(false) bool dragging,
    @Default(true) bool loading,
    LatLng? origin,
    LatLng? destination,
    @Default(Location(
      place: 'Tondano',
      latitude: 1.3020014,
      longitude: 124.9030992,
    ))
    Location fallbackLocation,
  }) = _LocationState;
}
