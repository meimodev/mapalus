import 'dart:math' show max;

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

  // The map waits for this: it centres on the part above the panel, where the pin is,
  // and keeps the Google logo in sight.
  final _panelKey = GlobalKey();
  double? _panelHeight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _panelHeight = _panelKey.currentContext!.size!.height);
    });
  }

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

    final safe = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final covered = safe.bottom + (_panelHeight ?? 0);

    return Scaffold(
      backgroundColor: context.colors.canvas,
      // The panel moves above the keyboard by itself; the map stays as it is.
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          if (_panelHeight != null) ...[
            GoogleMap(
              initialCameraPosition: CameraPosition(target: _target, zoom: 16),
              padding: EdgeInsets.only(bottom: covered),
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
            Positioned.fill(
              bottom: covered,
              child: IgnorePointer(
                child: Center(
                  // The tip marks the point; it is 11/12 down the icon.
                  child: Transform.translate(
                    offset: const Offset(0, -40 * 5 / 12),
                    child: Icon(
                      Icons.location_on_rounded,
                      color: context.colors.brandInk,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
          ],
          // Keeps the clock and battery readable on the light map.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: safe.top * 1.5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      context.colors.canvas,
                      context.colors.canvas.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: safe.top + 8.h,
            left: 20.w,
            child: Semantics(
              button: true,
              label: 'Tutup',
              child: const MCircleBack(icon: Icons.close_rounded),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: max(safe.bottom, keyboard),
            child: Padding(
              key: _panelKey,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: widget.landmark == null
                  ? _confirmButton()
                  : MCard(
                      elevated: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          MField(
                            label: 'Patokan (opsional)',
                            placeholder: 'Misal: pagar biru, sebelah masjid',
                            controller: _landmark,
                          ),
                          SizedBox(height: 12.h),
                          _confirmButton(),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _confirmButton() => MButton(
    full: true,
    size: MButtonSize.lg,
    label: 'Konfirmasi lokasi',
    loading: _confirming,
    onPressed: _confirm,
  );
}
