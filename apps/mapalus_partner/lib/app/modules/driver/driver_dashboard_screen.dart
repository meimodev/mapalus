import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/widgets/settings_gear_button.dart';

/// Driver dashboard per `design/screens-partner.jsx` ScrDriverDash.
/// Dummy data — the intercity rides domain has no backend model yet
/// (see `docs/REVAMP_PLAN.md` Iter 3.5/5).
class DriverDashboardScreen extends ConsumerWidget {
  const DriverDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const trips = <_Trip>[
      _Trip('13:00', 'Megamas, Manado', 'Tomohon', '2 pax', 'Berikutnya', true),
      _Trip(
        '16:30',
        'Manado Town Square',
        'Bitung Pelabuhan',
        '1 pax',
        'Terjadwal',
        false,
      ),
      _Trip(
        '19:00',
        'Sam Ratulangi Apt.',
        'Airport SAM',
        '3 pax',
        'Terjadwal',
        false,
      ),
    ];

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Gap.h16,
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, Roy',
                        style: context.text.small.copyWith(
                          color: context.colors.inkLo,
                        ),
                      ),
                      Gap.h4,
                      Text('Jadwal hari ini', style: context.text.displayMd),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: BaseSize.w12,
                    vertical: BaseSize.h6,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.successSoft,
                    borderRadius: BorderRadius.circular(BaseSize.radiusPill),
                    border: Border.all(color: context.colors.success),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.colors.success,
                        ),
                      ),
                      Gap.w4,
                      Text(
                        'Aktif',
                        style: context.text.tab.w600.copyWith(
                          color: context.colors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                Gap.w12,
                const SettingsGearButton(),
              ],
            ),
            Gap.h16,
            const _EarningsCard(),
            Gap.h16,
            Text('Trip terjadwal', style: context.text.bodyStrong),
            Gap.h8,
            ...trips.map(
              (t) => Padding(
                padding: EdgeInsets.only(bottom: BaseSize.h12),
                child: _TripCard(
                  trip: t,
                  onTap: t.active
                      ? () => context.pushNamed('driver-trip')
                      : null,
                ),
              ),
            ),
            Gap.h24,
          ],
        ),
      ),
    );
  }
}

class _Trip {
  const _Trip(
    this.time,
    this.from,
    this.to,
    this.pax,
    this.status,
    this.active,
  );
  final String time;
  final String from;
  final String to;
  final String pax;
  final String status;
  final bool active;
}

class _EarningsCard extends StatelessWidget {
  const _EarningsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        gradient: context.colors.fade(
          context.colors.surface,
          context.colors.surfaceHi,
        ),
        borderRadius: BorderRadius.circular(BaseSize.radiusLg),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PENDAPATAN HARI INI',
            style: context.text.overline.copyWith(color: context.colors.inkLo),
          ),
          Gap.h8,
          Text('Rp 245.000', style: context.text.displayMd.tabular),
          Gap.h12,
          Row(
            children: [
              Text(
                '3 trip selesai',
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
              Gap.w16,
              Text(
                '5 jam aktif',
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip, this.onTap});

  final _Trip trip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      onTap: onTap,
      background: trip.active ? context.colors.brandTile : null,
      borderColor: trip.active ? context.colors.brand : null,
      child: OnBrandTile(
        active: trip.active,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  trip.time,
                  style: context.text.h3.copyWith(color: context.colors.inkHi),
                ),
                Text(
                  trip.status,
                  style: context.text.small.copyWith(
                    color: trip.active
                        ? context.colors.brandInk
                        : context.colors.inkLo,
                  ),
                ),
              ],
            ),
            Gap.h12,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.colors.brand,
                      ),
                    ),
                    Container(
                      width: 2,
                      height: 24,
                      color: context.colors.borderStrong,
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      color: context.colors.danger,
                    ),
                  ],
                ),
                Gap.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.from,
                        style: context.text.bodyMedium.copyWith(
                          color: context.colors.inkHi,
                        ),
                      ),
                      Gap.h12,
                      Text(
                        trip.to,
                        style: context.text.bodyMedium.copyWith(
                          color: context.colors.inkHi,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  trip.pax,
                  style: context.text.small.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
