import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Admin: review pending kurir registrations and approve/suspend them. The
/// vetting gate from CONTEXT.md "Pendaftaran kurir".
class DriverApprovalScreen extends ConsumerWidget {
  const DriverApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending =
        ref.watch(_driversProvider(DriverStatus.pending)).value ?? const [];

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Verifikasi kurir'),
      body: SafeArea(
        child: pending.isEmpty
            ? const Center(
                child: MEmptyState(
                  icon: Icons.verified_user_outlined,
                  title: 'Tidak ada antrean',
                  subtitle: 'Semua pendaftaran kurir sudah ditinjau.',
                ),
              )
            : ListView.separated(
                padding: EdgeInsets.all(20.w),
                itemCount: pending.length,
                separatorBuilder: (_, _) => SizedBox(height: 12.h),
                itemBuilder: (_, i) => _DriverCard(driver: pending[i]),
              ),
      ),
    );
  }
}

class _DriverCard extends ConsumerWidget {
  const _DriverCard({required this.driver});
  final Driver driver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(driverRepoProvider);
    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(driver.name, style: BaseTypography.h3),
          Gap.h4,
          Text(
            '${driver.phone} · ${driver.vehicle} ${driver.plate}'.trim(),
            style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
          ),
          Gap.h12,
          Row(
            children: [
              Expanded(
                child: MButton(
                  label: 'Tolak',
                  variant: MButtonVariant.secondary,
                  full: true,
                  onPressed: () =>
                      repo.setStatus(driver, DriverStatus.suspended),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                flex: 2,
                child: MButton(
                  label: 'Setujui',
                  full: true,
                  onPressed: () =>
                      repo.setStatus(driver, DriverStatus.approved),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Local stream of drivers filtered by vetting status.
final _driversProvider = StreamProvider.family<List<Driver>, DriverStatus>((
  ref,
  status,
) {
  return ref.watch(driverRepoProvider).watchDrivers(status: status);
});
