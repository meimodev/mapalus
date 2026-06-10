import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../auth/admin_auth.dart';

/// Verifikasi kurir — two views over the same Driver population (see CONTEXT.md
/// "Antrean vs Riwayat"). **Antrean**: the live `pending` vetting queue, worked
/// as a master/detail action surface. **Riwayat**: settled decisions
/// (`approved`/`suspended`), read-only, showing who decided and when.
final pendingDriversProvider = StreamProvider<List<Driver>>(
  (ref) =>
      ref.watch(driverRepoProvider).watchDrivers(status: DriverStatus.pending),
);

/// All drivers — Riwayat filters this to the settled (non-`pending`) ones
/// client-side (admin-scale data; no composite query/index — see ADR-0008).
final allDriversProvider = StreamProvider<List<Driver>>(
  (ref) => ref.watch(driverRepoProvider).watchDrivers(),
);

class DriverApprovalScreen extends ConsumerStatefulWidget {
  const DriverApprovalScreen({super.key});

  @override
  ConsumerState<DriverApprovalScreen> createState() =>
      _DriverApprovalScreenState();
}

class _DriverApprovalScreenState extends ConsumerState<DriverApprovalScreen> {
  String? _selectedId;
  int _tab = 0; // 0 = Antrean, 1 = Riwayat

  @override
  Widget build(BuildContext context) {
    final pendingCount = ref.watch(pendingDriversProvider).value?.length;

    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminSegmented(
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
            segments: [
              AdminSegment('Antrean', count: pendingCount),
              const AdminSegment('Riwayat'),
            ],
          ),
          const SizedBox(height: AdminSpace.x5),
          Expanded(
            child: _tab == 0
                ? _AntreanView(
                    selectedId: _selectedId,
                    onSelect: (id) => setState(() => _selectedId = id),
                  )
                : const _RiwayatView(),
          ),
        ],
      ),
    );
  }
}

// ── Antrean (pending vetting queue) ──────────────────────────────────────────

class _AntreanView extends ConsumerWidget {
  const _AntreanView({required this.selectedId, required this.onSelect});

  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          (d) => d.id == selectedId,
          orElse: () => pending.first,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 320,
              child: _PendingList(
                drivers: pending,
                selectedId: selected.id,
                onSelect: (d) => onSelect(d.id),
              ),
            ),
            const SizedBox(width: AdminSpace.x5),
            Expanded(child: _DriverDetail(driver: selected)),
          ],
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
    // Provenance stamped on the decision — the signed-in operator (ADR-0008).
    final decidedBy =
        ref.watch(adminAuthStateProvider).value?.email ?? '';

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
                onPressed: () => repo.setStatus(
                  driver,
                  DriverStatus.suspended,
                  decidedBy: decidedBy,
                ),
              ),
              const SizedBox(width: AdminSpace.x3),
              AdminButton(
                label: 'Setujui',
                onPressed: () => repo.setStatus(
                  driver,
                  DriverStatus.approved,
                  decidedBy: decidedBy,
                ),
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

// ── Riwayat (settled-decision audit view) ────────────────────────────────────

class _RiwayatView extends ConsumerWidget {
  const _RiwayatView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allAsync = ref.watch(allDriversProvider);

    return allAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Gagal memuat riwayat',
        subtitle: '$e',
      ),
      data: (all) {
        // Settled decisions only, newest first. Drivers decided before the
        // stamp existed have a null decidedAt and sort to the bottom.
        final history =
            all.where((d) => d.status != DriverStatus.pending).toList()
              ..sort((a, b) {
                final av = a.decidedAt;
                final bv = b.decidedAt;
                if (av == null && bv == null) return 0;
                if (av == null) return 1;
                if (bv == null) return -1;
                return bv.compareTo(av);
              });

        if (history.isEmpty) {
          return const AdminEmptyState(
            icon: Icons.history,
            title: 'Belum ada riwayat',
            subtitle: 'Keputusan verifikasi kurir akan tampil di sini.',
          );
        }

        return AdminTable(
          columns: const [
            AdminColumn('Kurir', flex: 3),
            AdminColumn('Kendaraan', flex: 3),
            AdminColumn('Status', flex: 2),
            AdminColumn('Diputuskan', flex: 2),
            AdminColumn('Oleh', flex: 3),
          ],
          rows: [
            for (final d in history)
              [
                _NameCell(name: d.name, phone: d.phone),
                Text(
                  d.vehicle.isEmpty
                      ? '—'
                      : [d.vehicle, d.plate].where((s) => s.isNotEmpty).join(' · '),
                  style: AdminType.body,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _StatusBadge(status: d.status),
                ),
                Text(
                  _formatDecidedAt(d.decidedAt),
                  style: AdminType.small.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  d.decidedBy.isEmpty ? '—' : d.decidedBy,
                  style: AdminType.small,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
          ],
        );
      },
    );
  }
}

class _NameCell extends StatelessWidget {
  const _NameCell({required this.name, required this.phone});
  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: AdminType.bodyStrong),
        if (phone.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(phone, style: AdminType.small),
        ],
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final DriverStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      DriverStatus.approved => const AdminStatusBadge(
        label: 'Disetujui',
        icon: Icons.check_circle_outline,
        color: BaseColor.success,
        soft: BaseColor.successSoft,
      ),
      DriverStatus.suspended => const AdminStatusBadge(
        label: 'Ditolak',
        icon: Icons.cancel_outlined,
        color: BaseColor.danger,
        soft: BaseColor.dangerSoft,
      ),
      DriverStatus.pending => const AdminStatusBadge(
        label: 'Menunggu',
        icon: Icons.schedule,
        color: BaseColor.warning,
        soft: BaseColor.warningSoft,
      ),
    };
  }
}

String _formatDecidedAt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
}
