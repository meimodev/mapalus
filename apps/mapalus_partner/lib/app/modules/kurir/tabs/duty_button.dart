import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Whether orders that need a kurir now ring on this phone. Tapping it opens the slide that changes it.
class DutyButton extends ConsumerWidget {
  const DutyButton({super.key, required this.on});
  final bool on;

  @override
  Widget build(BuildContext context, WidgetRef ref) => HeaderIconButton(
    icon: on
        ? Icons.notifications_active_rounded
        : Icons.notifications_off_outlined,
    label: on ? 'Siap terima pesanan' : 'Tidak terima pesanan',
    active: on,
    onTap: () async {
      final changed = await showMSheet<bool>(
        context: context,
        builder: (_) => DutySheet(on: on),
      );
      if (changed == true && !on && context.mounted) {
        await allowAlarm(context, ref);
        await ref.read(locationRepoProvider).requestLocationPermission();
        ref.invalidate(courierTrackingProvider);
      }
    },
  );
}

/// Closes with true once the change is saved. If that fails it stays and says why.
class DutySheet extends ConsumerStatefulWidget {
  const DutySheet({super.key, required this.on});

  /// How it is now.
  final bool on;

  @override
  ConsumerState<DutySheet> createState() => _DutySheetState();
}

class _DutySheetState extends ConsumerState<DutySheet> {
  String? _error;

  Future<void> _change() async {
    setState(() => _error = null);
    try {
      await ref.read(driverRepoProvider).setOnDuty(!widget.on);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MSheetHeader(
        title: widget.on ? 'Kamu siap terima pesanan' : 'Siap terima pesanan?',
        subtitle: widget.on
            ? 'HP berdering saat ada pesanan untukmu.'
            : 'HP akan berdering saat ada pesanan untukmu. Selama kamu siap, '
                  'Mapalus memakai lokasimu untuk mencari pesanan terdekat, '
                  'juga saat aplikasi tidak dibuka.',
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MSwipeToConfirm(
              label: widget.on
                  ? 'Geser untuk nonaktifkan'
                  : 'Geser untuk aktifkan',
              confirmedLabel: 'Menyimpan…',
              onConfirmed: _change,
            ),
            if (_error case final error?) ...[
              Gap.h12,
              Text(
                error,
                textAlign: TextAlign.center,
                style: context.text.small.copyWith(
                  color: context.colors.danger,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

/// Shown only while this kurir is on duty and the phone does not say where they are.
class LocationCard extends ConsumerStatefulWidget {
  const LocationCard({super.key});

  @override
  ConsumerState<LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends ConsumerState<LocationCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // From the settings.
        if (ref.read(courierTrackingProvider).hasError) {
          ref.invalidate(courierTrackingProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(courierTrackingProvider);
    // Trying again keeps the old error until the first place is known.
    if (!tracking.hasError || tracking.isLoading) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h16),
      child: MCard(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Lokasi belum aktif', style: context.text.h3),
            Gap.h4,
            Text(
              'Tanpa lokasi, pesanan ditawarkan ke kurir lain lebih dulu.',
              style: context.text.body,
            ),
            Gap.h12,
            AsyncButton(
              label: 'Aktifkan lokasi',
              variant: MButtonVariant.secondary,
              action: () async {
                await ref.read(locationRepoProvider).allow();
                ref.invalidate(courierTrackingProvider);
              },
            ),
          ],
        ),
      ),
    );
  }
}
