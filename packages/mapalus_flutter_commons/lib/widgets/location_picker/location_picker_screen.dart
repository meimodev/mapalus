import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Shared center-pin location picker — Mapalus Revamp `screens-flows.jsx`
/// ScrCheckoutMap. Backed by [LocationNotifier], which drives the real
/// device-GPS centering + location-permission flow. Returns the picked
/// [Location] via `Navigator.pop`.
///
/// Used by both apps: the consumer picks a delivery destination, the partner
/// picks its store's map point (the ongkir origin — see
/// docs/adr/0010-partner-map-point-ongkir-origin.md).
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key, this.initialLocation});

  final Location? initialLocation;

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  late LatLng _target = _initialTarget();

  LatLng _initialTarget() {
    final loc = widget.initialLocation;
    if (loc != null) return LatLng(loc.latitude, loc.longitude);
    return const LatLng(1.3020014, 124.9030992);
  }

  @override
  Widget build(BuildContext context) {
    final provider = locationProvider(widget.initialLocation);
    // Keep the (auto-dispose) notifier alive for as long as the picker is
    // mounted: the GoogleMap's onMapCreated fires asynchronously after the
    // native view is built, and a read-only reference would let the provider
    // dispose first (UnmountedRefException when the callback touches `state`).
    ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: MAppBar(
        title: 'Pilih lokasi',
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: BaseColor.inkLo),
          onPressed: () => Navigator.pop(context),
        ),
        showBack: false,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _target, zoom: 16),
            onMapCreated: notifier.onMapCreated,
            onCameraMove: (pos) => _target = pos.target,
            minMaxZoomPreference: const MinMaxZoomPreference(5, 19),
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            tiltGesturesEnabled: false,
            compassEnabled: false,
            rotateGesturesEnabled: false,
            trafficEnabled: false,
            buildingsEnabled: false,
          ),
          const Center(
            child: Icon(
              Icons.location_on_rounded,
              color: BaseColor.brand,
              size: 40,
            ),
          ),
          Positioned(
            left: 20.w,
            right: 20.w,
            bottom: 24.h + MediaQuery.of(context).padding.bottom,
            child: MButton(
              full: true,
              size: MButtonSize.lg,
              label: 'Konfirmasi lokasi',
              onPressed: () {
                Navigator.pop(
                  context,
                  Location(
                    latitude: _target.latitude,
                    longitude: _target.longitude,
                    place:
                        '${_target.latitude.toStringAsFixed(4)}, ${_target.longitude.toStringAsFixed(4)}',
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
