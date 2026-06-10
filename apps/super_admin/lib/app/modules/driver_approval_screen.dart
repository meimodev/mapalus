import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';

/// Verifikasi kurir — master/detail vetting queue. Pending kurir on the left,
/// full detail + approve/suspend on the right. See CONTEXT.md "Pendaftaran
/// kurir".
final pendingDriversProvider = StreamProvider<List<Driver>>(
  (ref) =>
      ref.watch(driverRepoProvider).watchDrivers(status: DriverStatus.pending),
);

class DriverApprovalScreen extends ConsumerStatefulWidget {
  const DriverApprovalScreen({super.key});

  @override
  ConsumerState<DriverApprovalScreen> createState() =>
      _DriverApprovalScreenState();
}

class _DriverApprovalScreenState extends ConsumerState<DriverApprovalScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final pendingAsync = ref.watch(pendingDriversProvider);

    return pendingAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Gagal memuat antrean',
        subtitle: '$e',
      ),
      data: (pending) {
        if (pending.isEmpty) {
          return const AdminEmptyState(
            icon: Icons.verified_user_outlined,
            title: 'Tidak ada antrean',
            subtitle: 'Semua pendaftaran kurir sudah ditinjau.',
          );
        }
        final selected = pending.firstWhere(
          (d) => d.id == _selectedId,
          orElse: () => pending.first,
        );
        return Padding(
          padding: const EdgeInsets.all(AdminSpace.x6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 320,
                child: _PendingList(
                  drivers: pending,
                  selectedId: selected.id,
                  onSelect: (d) => setState(() => _selectedId = d.id),
                ),
              ),
              const SizedBox(width: AdminSpace.x5),
              Expanded(child: _DriverDetail(driver: selected)),
            ],
          ),
        );
      },
    );
  }
}

class _PendingList extends StatelessWidget {
  const _PendingList({
    required this.drivers,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Driver> drivers;
  final String selectedId;
  final ValueChanged<Driver> onSelect;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(AdminSpace.x2),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: drivers.length,
        itemBuilder: (_, i) {
          final d = drivers[i];
          final active = d.id == selectedId;
          return Material(
            color: active ? BaseColor.brandSoft : BaseColor.transparent,
            borderRadius: BorderRadius.circular(AdminRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              onTap: () => onSelect(d),
              child: Padding(
                padding: const EdgeInsets.all(AdminSpace.x3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.name, style: AdminType.bodyStrong),
                    const SizedBox(height: 2),
                    Text(d.phone, style: AdminType.small),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DriverDetail extends ConsumerWidget {
  const _DriverDetail({required this.driver});
  final Driver driver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(driverRepoProvider);
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(driver.name, style: AdminType.h1),
          const SizedBox(height: AdminSpace.x2),
          _Field(label: 'Telepon', value: driver.phone),
          _Field(label: 'Kendaraan', value: driver.vehicle),
          _Field(label: 'Plat', value: driver.plate),
          const SizedBox(height: AdminSpace.x5),
          // TODO(admin): document/ID photos render here once captured at
          // onboarding — the detail pane is sized to hold them.
          Row(
            children: [
              AdminButton(
                label: 'Tolak',
                variant: AdminButtonVariant.danger,
                onPressed: () => repo.setStatus(driver, DriverStatus.suspended),
              ),
              const SizedBox(width: AdminSpace.x3),
              AdminButton(
                label: 'Setujui',
                onPressed: () => repo.setStatus(driver, DriverStatus.approved),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AdminSpace.x3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: AdminType.label)),
          Expanded(
            child: Text(value.isEmpty ? '—' : value, style: AdminType.body),
          ),
        ],
      ),
    );
  }
}
