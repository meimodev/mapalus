import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/widgets/button_main.dart';
import 'package:mapalus/app/widgets/card_navigation.dart';
import 'package:mapalus/app/widgets/google_map_wrapper.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';


class LocationScreen extends ConsumerWidget {
  const LocationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locState = ref.watch(locationNotifierProvider(null));

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            top: 0,
            left: 0,
            child: GoogleMapWrapper(
              onCameraIdle: (pos) =>
                  ref.read(locationNotifierProvider(null).notifier).onCameraIdle(pos),
              onMapCreated: (c) =>
                  ref.read(locationNotifierProvider(null).notifier).onMapCreated(c),
              defaultPosition: locState.origin ??
                  LatLng(
                    locState.fallbackLocation.latitude,
                    locState.fallbackLocation.longitude,
                  ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                CardNavigation(
                  title: 'Pilih Lokasi',
                  onPressedBack: () => Navigator.pop(context),
                  isInverted: true,
                  isCircular: true,
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: locState.dragging
                        ? const SizedBox()
                        : LoadingWrapper(
                            loading: locState.loading,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: BaseSize.customWidth(100),
                                  child: ButtonMain(
                                    title: 'Pilih',
                                    onPressed: () => _onPressedSelectLocation(context, ref),
                                  ),
                                ),
                                Gap.h12,
                                Icon(
                                  Icons.location_on,
                                  color: BaseColor.primary3,
                                  size: 40.sp,
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _onPressedSelectLocation(BuildContext context, WidgetRef ref) {
    final locState = ref.read(locationNotifierProvider(null));
    if (locState.destination == null) return;
    final result = Location(
      place: 'Lokasi terpilih',
      latitude: locState.destination!.latitude,
      longitude: locState.destination!.longitude,
    );
    if (context.mounted) {
      Navigator.of(context).pop(result);
    }
  }
}
