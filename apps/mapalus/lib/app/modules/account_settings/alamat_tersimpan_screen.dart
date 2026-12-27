import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:uuid/uuid.dart';

/// Profil — Alamat tersimpan. Maps to `screens-pesanan-profil.jsx`
/// ScrSavedAddresses. Backed by [AddressRepo].
class AlamatTersimpanScreen extends ConsumerWidget {
  const AlamatTersimpanScreen({super.key});

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    String userId,
    Future<void> Function(AddressRepo repo) change,
  ) async {
    final repo = ref.read(addressRepoProvider);
    final done = await tryOrTell(context, () => change(repo));
    if (done && context.mounted) ref.invalidate(userAddressesProvider(userId));
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref,
    String userId, {
    SavedAddress? existing,
  }) async {
    final repo = ref.read(addressRepoProvider);
    await showMSheet<void>(
      context: context,
      builder: (_) => _AddressForm(
        existing: existing,
        onSave: existing == null ? repo.add : repo.save,
      ),
    );
    // Also when it failed: the address may have been saved and only the answer lost.
    if (context.mounted) ref.invalidate(userAddressesProvider(userId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return Scaffold(
        backgroundColor: context.colors.canvas,
        appBar: const MAppBar(title: 'Alamat tersimpan'),
        body: const MEmptyState(
          icon: Icons.location_off_outlined,
          title: 'Masuk untuk menyimpan alamat',
          subtitle: 'Alamat tersimpan butuh akun.',
        ),
      );
    }

    final userId = user.id;
    final addressesAsync = ref.watch(userAddressesProvider(userId));

    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Alamat tersimpan'),
      body: addressesAsync.when(
        loading: () => const Center(child: MLoading()),
        error: (e, _) => Padding(
          padding: EdgeInsets.all(20.w),
          child: MEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Gagal memuat',
            subtitle: AppException.messageOf(e),
            actionLabel: 'Coba lagi',
            onAction: () => ref.invalidate(userAddressesProvider(userId)),
          ),
        ),
        data: (addresses) {
          if (addresses.isEmpty) {
            return const MEmptyState(
              icon: Icons.location_on_outlined,
              title: 'Belum ada alamat',
              subtitle: 'Tambah alamat untuk pengantaran lebih cepat.',
            );
          }
          return ListView.separated(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 100.h),
            itemCount: addresses.length,
            separatorBuilder: (_, _) => SizedBox(height: 10.h),
            itemBuilder: (_, i) {
              final a = addresses[i];
              return MCard(
                borderColor: a.isPrimary
                    ? context.colors.brand
                    : context.colors.border,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: BoxDecoration(
                        color: context.colors.brandSoft,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 16.sp,
                        color: context.colors.brand,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  a.label,
                                  style: context.text.bodyStrong.copyWith(
                                    color: context.colors.inkHi,
                                  ),
                                ),
                              ),
                              if (a.isPrimary) ...[
                                SizedBox(width: 6.w),
                                const MBadge(
                                  label: 'Utama',
                                  tone: MBadgeTone.brand,
                                  dense: true,
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            a.address,
                            style: context.text.caption.copyWith(
                              color: context.colors.ink,
                              height: 1.4,
                            ),
                          ),
                          if (a.detail.isNotEmpty) ...[
                            SizedBox(height: 2.h),
                            Text(
                              a.detail,
                              style: context.text.caption.copyWith(
                                color: context.colors.inkLo,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        size: 18.sp,
                        color: context.colors.inkLo,
                      ),
                      onSelected: (v) {
                        switch (v) {
                          case 'edit':
                            _openForm(context, ref, userId, existing: a);
                          case 'primary':
                            _change(
                              context,
                              ref,
                              userId,
                              (repo) => repo.save(a.copyWith(isPrimary: true)),
                            );
                          case 'delete':
                            _change(
                              context,
                              ref,
                              userId,
                              (repo) => repo.delete(a.id),
                            );
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                        if (!a.isPrimary)
                          const PopupMenuItem(
                            value: 'primary',
                            child: Text('Jadikan utama'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: MButton(
            full: true,
            size: MButtonSize.lg,
            label: 'Tambah alamat baru',
            leading: const Icon(Icons.add_rounded),
            onPressed: () => _openForm(context, ref, userId),
          ),
        ),
      ),
    );
  }
}

class _AddressForm extends StatefulWidget {
  const _AddressForm({this.existing, required this.onSave});
  final SavedAddress? existing;
  final Future<void> Function(SavedAddress address) onSave;

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  late final _labelCtrl = TextEditingController(
    text: widget.existing?.label ?? '',
  );
  late final _addressCtrl = TextEditingController(
    text: widget.existing?.address ?? '',
  );
  late final _detailCtrl = TextEditingController(
    text: widget.existing?.detail ?? '',
  );
  late bool _primary = widget.existing?.isPrimary ?? false;

  /// Kept when saving again after a failure, so the address cannot be added twice.
  late final _id = widget.existing?.id ?? const Uuid().v4();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _labelCtrl.dispose();
    _addressCtrl.dispose();
    _detailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final label = _labelCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    if (label.isEmpty || address.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    // A new address text no longer belongs to the old map point; checkout asks for it again.
    final moved = address != widget.existing?.address;
    try {
      await widget.onSave(
        (widget.existing ?? SavedAddress(id: _id, label: '', address: ''))
            .copyWith(
              label: label,
              address: address,
              detail: _detailCtrl.text.trim(),
              isPrimary: _primary,
              lat: moved ? null : widget.existing?.lat,
              lng: moved ? null : widget.existing?.lng,
            ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSheetHeader(
            title: widget.existing == null ? 'Tambah alamat' : 'Ubah alamat',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MField(
                  label: 'Label',
                  placeholder: 'Rumah, Kantor…',
                  controller: _labelCtrl,
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: 12.h),
                MField(
                  label: 'Alamat',
                  placeholder: 'Jalan, nomor, area',
                  controller: _addressCtrl,
                  multiline: true,
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: 12.h),
                MField(
                  label: 'Detail (opsional)',
                  placeholder: 'Patokan, lantai, catatan',
                  controller: _detailCtrl,
                  error: _error,
                ),
                SizedBox(height: 12.h),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _primary,
                  activeThumbColor: context.colors.brand,
                  title: Text(
                    'Jadikan alamat utama',
                    style: context.text.body.copyWith(
                      color: context.colors.inkHi,
                    ),
                  ),
                  onChanged: (v) => setState(() => _primary = v),
                ),
                SizedBox(height: 8.h),
                MButton(
                  full: true,
                  label: 'Simpan alamat',
                  loading: _saving,
                  onPressed:
                      _saving ||
                          _labelCtrl.text.trim().isEmpty ||
                          _addressCtrl.text.trim().isEmpty
                      ? null
                      : _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
