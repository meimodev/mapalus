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
  const LocationPickerScreen({super.key, this.initialLocation, this.landmark});

  final Location? initialLocation;

  /// The patokan to start from. Where given, the picker also asks for it and looks up
  /// the address of the point; without it only the point matters.
  final String? landmark;

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  late LatLng _target = _initialTarget();
  late final _landmark = TextEditingController(text: widget.landmark);
  bool _confirming = false;

  @override
  void dispose() {
    _landmark.dispose();
    super.dispose();
  }

  LatLng _initialTarget() {
    final loc = widget.initialLocation;
    if (loc != null) return LatLng(loc.latitude, loc.longitude);
    return const LatLng(1.3020014, 124.9030992);
  }

  Future<void> _confirm() async {
    final target = _target;
    final detail = _landmark.text.trim();
    setState(() => _confirming = true);
    final place = widget.landmark == null ? '' : await _addressOf(target);
    // Closed while the address was looked up.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.pop(
      context,
      Location(
        latitude: target.latitude,
        longitude: target.longitude,
        place: place,
        detail: detail,
      ),
    );
  }

  /// An address already there stays while the pin does: the customer may have typed it.
  Future<String> _addressOf(LatLng target) async {
    if (widget.initialLocation case final before?
        when before.place.contains(RegExp('[A-Za-z]')) &&
            Geolocator.distanceBetween(
                  before.latitude,
                  before.longitude,
                  target.latitude,
                  target.longitude,
                ) <
                5) {
      return before.place;
    }
    return LocationRepo.instance.addressAt(target.latitude, target.longitude);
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
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _target,
                    zoom: 16,
                  ),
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
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.landmark != null) ...[
                    MField(
                      label: 'Patokan (opsional)',
                      placeholder: 'Misal: pagar biru, sebelah masjid',
                      controller: _landmark,
                    ),
                    SizedBox(height: 16.h),
                  ],
                  MButton(
                    full: true,
                    size: MButtonSize.lg,
                    label: 'Konfirmasi lokasi',
                    loading: _confirming,
                    onPressed: _confirm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
