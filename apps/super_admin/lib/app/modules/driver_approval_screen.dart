import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';

/// Verifikasi kurir — two views over the same Driver population (see CONTEXT.md
/// "Antrean vs Riwayat"). **Antrean**: the live `pending` vetting queue, worked
/// as a master/detail action surface. **Riwayat**: settled decisions
/// (`approved`/`suspended`), read-only, showing who decided and when.
final pendingDriversProvider = StreamProvider.autoDispose<List<Driver>>(
  (ref) =>
      ref.watch(driverRepoProvider).watchDrivers(status: DriverStatus.pending),
);

/// Riwayat: the kurir with a decision, the latest first. One decided before the stamp existed is last.
final _historyProvider = StreamProvider.autoDispose<ListPage<Driver>>((ref) {
  final window = ref.watch(listWindowProvider('history'));
  return ref
      .watch(driverRepoProvider)
      .watchDecided(latest: true, limit: window.rows + 1)
      .map((loaded) => pageOf(loaded, window));
});

/// Null if the kurir sent none, as with an older partner app.
final idPhotoProvider = FutureProvider.autoDispose
    .family<Uint8List?, (String, IdPhoto)>(
      (ref, key) => ref.watch(driverRepoProvider).idPhoto(key.$1, key.$2),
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
      skipError: true, // keep what we have while it retries
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Gagal memuat antrean',
        subtitle: AppException.messageOf(e),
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
            color: active ? context.colors.brandTile : Colors.transparent,
            borderRadius: BorderRadius.circular(AdminRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              onTap: () => onSelect(d),
              child: Padding(
                padding: const EdgeInsets.all(AdminSpace.x3),
                child: OnBrandTile(
                  active: active,
                  builder: (context) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.name, style: context.adminText.bodyStrong),
                      const SizedBox(height: 2),
                      Text(d.phone, style: context.adminText.small),
                    ],
                  ),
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
    // The database stamps who decided and when (ADR-0008).
    void decide(DriverStatus status) => tryOrTell(
      context,
      () => ref.read(driverRepoProvider).setStatus(driver.id, status),
    );

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Only this part scrolls, so the decision stays in reach.
          Flexible(
            child: SingleChildScrollView(
              key: ValueKey(driver.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(driver.name, style: context.adminText.h1),
                  const SizedBox(height: AdminSpace.x2),
                  AdminField(label: 'Telepon', value: driver.phone),
                  AdminField(label: 'Kendaraan', value: driver.vehicle),
                  AdminField(label: 'Plat', value: driver.plate),
                  const SizedBox(height: AdminSpace.x5),
                  Wrap(
                    spacing: AdminSpace.x4,
                    runSpacing: AdminSpace.x4,
                    children: [
                      for (final photo in IdPhoto.values)
                        _IdPhoto(driverId: driver.id, photo: photo),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AdminSpace.x3),
          Text(
            'Foto dihapus permanen begitu kamu menolak atau menyetujui.',
            style: context.adminText.small,
          ),
          const SizedBox(height: AdminSpace.x5),
          Row(
            children: [
              AdminButton(
                label: 'Tolak',
                variant: AdminButtonVariant.danger,
                onPressed: () => decide(DriverStatus.suspended),
              ),
              const SizedBox(width: AdminSpace.x3),
              AdminButton(
                label: 'Setujui',
                onPressed: () => decide(DriverStatus.approved),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IdPhoto extends ConsumerWidget {
  const _IdPhoto({required this.driverId, required this.photo});
  final String driverId;
  final IdPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = idPhotoProvider((driverId, photo));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(photo.label, style: context.adminText.label),
        const SizedBox(height: AdminSpace.x2),
        Container(
          width: 280,
          height: 200,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.colors.surfaceAlt,
            borderRadius: BorderRadius.circular(AdminRadius.md),
          ),
          child: ref
              .watch(key)
              .when(
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => AdminButton(
                  label: 'Gagal memuat, coba lagi',
                  variant: AdminButtonVariant.secondary,
                  onPressed: () => ref.invalidate(key),
                ),
                data: (bytes) => bytes == null
                    ? Text('Tidak ada foto', style: context.adminText.body)
                    : InkWell(
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(
                            child: InteractiveViewer(
                              maxScale: 6,
                              child: Image.memory(bytes),
                            ),
                          ),
                        ),
                        child: Image.memory(
                          bytes,
                          width: 280,
                          height: 200,
                          semanticLabel: '${photo.label}, perbesar',
                        ),
                      ),
              ),
        ),
      ],
    );
  }
}

// ── Riwayat (settled-decision audit view) ────────────────────────────────────

class _RiwayatView extends ConsumerWidget {
  const _RiwayatView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(_historyProvider);

    return historyAsync.when(
      // Keep what we have while it retries or loads more.
      skipError: true,
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Gagal memuat riwayat',
        subtitle: AppException.messageOf(e),
      ),
      data: (page) {
        final history = page.rows;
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
                      : [
                          d.vehicle,
                          d.plate,
                        ].where((s) => s.isNotEmpty).join(' · '),
                  style: context.adminText.body,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _StatusBadge(status: d.status),
                ),
                Text(
                  _formatDecidedAt(d.decidedAt),
                  style: context.adminText.small.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  d.decidedBy.isEmpty ? '—' : d.decidedBy,
                  style: context.adminText.small,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
          ],
          footer: page.more
              ? LoadMoreButton('history', loading: historyAsync.isLoading)
              : null,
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
        Text(name, style: context.adminText.bodyStrong),
        if (phone.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(phone, style: context.adminText.small),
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
      DriverStatus.approved => AdminStatusBadge(
        label: 'Disetujui',
        icon: Icons.check_circle_outline,
        color: context.colors.success,
        soft: context.colors.successSoft,
      ),
      DriverStatus.suspended => AdminStatusBadge(
        label: 'Ditolak',
        icon: Icons.cancel_outlined,
        color: context.colors.danger,
        soft: context.colors.dangerSoft,
      ),
      DriverStatus.pending => AdminStatusBadge(
        label: 'Menunggu',
        icon: Icons.schedule,
        color: context.colors.warning,
        soft: context.colors.warningSoft,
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
