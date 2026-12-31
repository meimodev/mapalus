import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';
import 'id_photos.dart';

final _couriersProvider = StreamProvider.autoDispose<ListPage<Driver>>((ref) {
  final window = ref.watch(listWindowProvider('couriers'));
  return ref
      .watch(driverRepoProvider)
      .watchDecided(search: window.search, limit: window.rows + 1)
      .map((loaded) => pageOf(loaded, window));
});

/// One kurir, whether or not the list has loaded them.
final _courierProvider = StreamProvider.autoDispose.family<Driver?, String>(
  (ref, id) => ref.watch(driverRepoProvider).watchDriver(id),
);

/// Manajemen kurir — every kurir a decision was made on: put their details right, suspend or reactivate them.
/// Also shows the ID photos, and deletes them when the kurir asks for it (ADR-0018). One who still waits is in
/// Verifikasi kurir. There is no "create": a kurir signs up
/// themself (CONTEXT.md "Pendaftaran kurir").
class CouriersScreen extends ConsumerStatefulWidget {
  const CouriersScreen({super.key});

  @override
  ConsumerState<CouriersScreen> createState() => _CouriersScreenState();
}

class _CouriersScreenState extends ConsumerState<CouriersScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final couriersAsync = ref.watch(_couriersProvider);
    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: couriersAsync.when(
        // Keep what we have while it retries, searches or loads more.
        skipError: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AdminEmptyState(
          icon: Icons.error_outline,
          title: 'Gagal memuat kurir',
          subtitle: AppException.messageOf(e),
        ),
        data: (page) {
          final couriers = page.rows;
          final id = _selectedId;
          final selected = id == null
              ? null
              : ref.watch(_courierProvider(id)).value ??
                    couriers.where((d) => d.id == id).firstOrNull;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 340,
                child: AdminDirectory(
                  entries: [
                    for (final d in couriers)
                      (
                        id: d.id,
                        name: d.name,
                        phone: d.phone,
                        active: d.status == DriverStatus.approved,
                      ),
                  ],
                  selectedId: id,
                  onSearch: ref
                      .read(listWindowProvider('couriers').notifier)
                      .search,
                  onSelect: (id) => setState(() => _selectedId = id),
                  emptyIcon: Icons.delivery_dining_outlined,
                  emptyTitle: 'Tidak ada kurir',
                  footer: page.more
                      ? LoadMoreButton(
                          'couriers',
                          loading: couriersAsync.isLoading,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: AdminSpace.x5),
              Expanded(
                child: selected == null
                    ? const AdminEmptyState(
                        icon: Icons.delivery_dining_outlined,
                        title: 'Pilih kurir',
                        subtitle:
                            'Kurir baru mendaftar sendiri di aplikasi mitra, '
                            'lalu ditinjau di Verifikasi kurir.',
                      )
                    : _CourierForm(
                        key: ValueKey(selected.id),
                        courier: selected,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CourierForm extends ConsumerStatefulWidget {
  const _CourierForm({super.key, required this.courier});
  final Driver courier;

  @override
  ConsumerState<_CourierForm> createState() => _CourierFormState();
}

class _CourierFormState extends ConsumerState<_CourierForm> {
  late final _name = TextEditingController(text: widget.courier.name);
  late final _phone = TextEditingController(text: widget.courier.phone);
  late final _vehicle = TextEditingController(text: widget.courier.vehicle);
  late final _plate = TextEditingController(text: widget.courier.plate);
  late final _bank = TextEditingController(text: widget.courier.bank);
  late final _number = TextEditingController(
    text: widget.courier.accountNumber,
  );
  late final _owner = TextEditingController(text: widget.courier.accountOwner);

  late bool _backup = widget.courier.isBackup;

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _vehicle.dispose();
    _plate.dispose();
    _bank.dispose();
    _number.dispose();
    _owner.dispose();
    super.dispose();
  }

  Future<void> _run(String done, Future<void> Function() change) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    String? error;
    try {
      await change();
    } catch (e) {
      error = AppException.messageOf(e);
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    }
  }

  void _save() {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    // An old record may have no phone, and stays editable.
    final samePhone = phone == widget.courier.phone;
    final bank = _bank.text.trim();
    final number = plainAccountNumber(_number.text);
    final owner = _owner.text.trim();
    final problem = name.isEmpty
        ? 'Nama kurir wajib diisi.'
        : !samePhone && !phone.isValidIdMobileNational
        ? const AppException('invalid-phone-number').message
        : bankAccountProblem(bank, number, owner);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    _run(
      'Kurir disimpan',
      () => ref
          .read(driverRepoProvider)
          .updateDetails(
            widget.courier.copyWith(
              name: name,
              phone: samePhone ? phone : phone.phoneCleanUseCountryCode,
              vehicle: _vehicle.text.trim(),
              plate: _plate.text.trim(),
              bank: bank,
              accountNumber: number,
              accountOwner: owner,
              isBackup: _backup,
            ),
          ),
    );
  }

  Future<void> _toggleActive() async {
    final active = widget.courier.status == DriverStatus.approved;
    if (active) {
      setState(() => _saving = true);
      final trips = await _trips();
      if (!mounted) return;
      setState(() => _saving = false);
      if (await _confirmSuspend(trips) != true) return;
    }
    if (!mounted) return;
    await _run(
      active ? 'Kurir dinonaktifkan' : 'Kurir diaktifkan',
      () => ref
          .read(driverRepoProvider)
          .setStatus(
            widget.courier.id,
            active ? DriverStatus.suspended : DriverStatus.approved,
          ),
    );
  }

  Future<void> _deletePhotos() async {
    final sure = await _confirm(
      title: 'Hapus foto KTP?',
      text:
          'Foto KTP dan selfie ${widget.courier.name} dihapus permanen dan '
          'tidak bisa diminta lagi lewat aplikasi. Hapus hanya jika kurir '
          'memintanya.',
      action: 'Hapus foto',
    );
    if (sure != true || !mounted) return;
    await _run('Foto dihapus', () async {
      await ref.read(driverRepoProvider).deleteIdPhotos(widget.courier.id);
      ref.invalidate(idPhotoProvider);
    });
  }

  /// The orders the kurir carries now. Null if that is not known.
  Future<List<String>?> _trips() async {
    try {
      final orders = await ref
          .read(orderRepoProvider)
          .readOrders(
            GetOrdersRequest(
              driverId: widget.courier.id,
              statuses: const {OrderStatus.claimed, OrderStatus.inTransit},
            ),
          );
      return [for (final o in orders) '#${o.number}'];
    } catch (_) {
      return null; // the question says to check it by hand
    }
  }

  /// A suspended kurir no longer sees their trip, so an order they carry would be left hanging.
  Future<bool?> _confirmSuspend(List<String>? trips) {
    final courier = widget.courier;
    final warning = trips == null
        ? ' Cek dulu di halaman Order apakah ia sedang mengantar.'
        : trips.isEmpty
        ? ''
        : ' Ia sedang membawa order ${trips.join(', ')} dan tidak bisa '
              'menyelesaikannya lagi di aplikasi. Hubungi dulu kurirnya.';
    return _confirm(
      title: 'Nonaktifkan kurir?',
      text:
          '${courier.name} tidak bisa mengambil order sampai diaktifkan '
          'kembali.$warning',
      action: 'Nonaktifkan',
    );
  }

  Future<bool?> _confirm({
    required String title,
    required String text,
    required String action,
  }) => showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.colors.surface,
      title: Text(title, style: ctx.adminText.h2),
      content: Text(text, style: ctx.adminText.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Batal', style: ctx.adminText.bodyStrong),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            action,
            style: ctx.adminText.bodyStrong.copyWith(color: ctx.colors.danger),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final courier = widget.courier;
    final active = courier.status == DriverStatus.approved;
    final hasPhoto = IdPhoto.values.any(
      (photo) => ref.watch(idPhotoProvider((courier.id, photo))).value != null,
    );
    return AdminCard(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(courier.name, style: context.adminText.h1),
                ),
                AdminActiveBadge(active: active),
              ],
            ),
            const SizedBox(height: AdminSpace.x4),
            AdminField(
              label: 'Rating',
              value: courier.rating > 0
                  ? courier.rating.toStringAsFixed(1)
                  : '',
            ),
            AdminField(
              label: 'Siap terima order',
              value: active && courier.onDuty ? 'Ya' : 'Tidak',
            ),
            AdminField(
              label: 'Diputuskan',
              value: [
                if (courier.decidedAt case final at?)
                  at.toStringFormatted('dd/MM/yyyy HH:mm'),
                if (courier.decidedBy.isNotEmpty) 'oleh ${courier.decidedBy}',
              ].join(' · '),
            ),
            const SizedBox(height: AdminSpace.x3),
            AdminTextField(controller: _name, label: 'Nama kurir'),
            const SizedBox(height: AdminSpace.x4),
            AdminTextField(
              controller: _phone,
              label: 'Telepon',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AdminSpace.x4),
            Row(
              children: [
                Expanded(
                  child: AdminTextField(
                    controller: _vehicle,
                    label: 'Kendaraan',
                  ),
                ),
                const SizedBox(width: AdminSpace.x4),
                Expanded(
                  child: AdminTextField(controller: _plate, label: 'Plat'),
                ),
              ],
            ),
            const SizedBox(height: AdminSpace.x4),
            Row(
              children: [
                Expanded(
                  child: AdminTextField(controller: _bank, label: 'Bank'),
                ),
                const SizedBox(width: AdminSpace.x4),
                Expanded(
                  child: AdminTextField(
                    controller: _number,
                    label: 'Nomor rekening',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AdminSpace.x4),
            AdminTextField(controller: _owner, label: 'Nama pemilik rekening'),
            const SizedBox(height: AdminSpace.x4),
            MergeSemantics(
              child: Row(
                children: [
                  Switch(
                    value: _backup,
                    onChanged: _saving
                        ? null
                        : (on) => setState(() => _backup = on),
                  ),
                  const SizedBox(width: AdminSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kurir Mapalus (cadangan)',
                          style: context.adminText.bodyStrong,
                        ),
                        Text(
                          'Berdering hanya jika tidak ada kurir lain yang '
                          'mengambil, juga saat tidak bertugas. Saldonya harus '
                          'selalu cukup.',
                          style: context.adminText.small,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AdminSpace.x5),
            if (_error case final error?) ...[
              Text(
                error,
                style: context.adminText.small.copyWith(
                  color: context.colors.danger,
                ),
              ),
              const SizedBox(height: AdminSpace.x4),
            ],
            Row(
              children: [
                AdminButton(
                  label: _saving ? 'Menyimpan…' : 'Simpan',
                  onPressed: _saving ? null : _save,
                ),
                const Spacer(),
                AdminButton(
                  label: active ? 'Nonaktifkan' : 'Aktifkan',
                  variant: active
                      ? AdminButtonVariant.danger
                      : AdminButtonVariant.secondary,
                  onPressed: _saving ? null : _toggleActive,
                ),
              ],
            ),
            const SizedBox(height: AdminSpace.x6),
            IdPhotos(driverId: courier.id),
            if (hasPhoto) ...[
              const SizedBox(height: AdminSpace.x4),
              AdminButton(
                label: 'Hapus foto KTP',
                variant: AdminButtonVariant.danger,
                onPressed: _saving ? null : _deletePhotos,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
