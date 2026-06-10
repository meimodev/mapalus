import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';

/// Manajemen mitra — admin CRUD over Partners (see CONTEXT.md "Mitra (Partner) —
/// admin sense"). Master-detail: a searchable partner list on the left, a
/// create/edit pane on the right. "Create" provisions both the Partner entity
/// and the phone link that makes it loginable (ADR-0009); "delete" is a
/// reversible deactivate, never a hard delete.
final partnersProvider = StreamProvider<List<Partner>>(
  (ref) => ref.watch(partnerRepoProvider).watchPartners(),
);

class PartnersScreen extends ConsumerStatefulWidget {
  const PartnersScreen({super.key});

  @override
  ConsumerState<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends ConsumerState<PartnersScreen> {
  String? _selectedId;
  bool _creating = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final partnersAsync = ref.watch(partnersProvider);

    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: partnersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AdminEmptyState(
          icon: Icons.error_outline,
          title: 'Gagal memuat mitra',
          subtitle: '$e',
        ),
        data: (partners) {
          final sorted = [...partners]
            ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          final filtered = _query.isEmpty
              ? sorted
              : sorted
                    .where(
                      (p) =>
                          p.name.toLowerCase().contains(_query) ||
                          p.phone.contains(_query),
                    )
                    .toList();

          Partner? selected;
          if (!_creating && _selectedId != null) {
            for (final p in sorted) {
              if (p.id == _selectedId) {
                selected = p;
                break;
              }
            }
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 340,
                child: _PartnerList(
                  partners: filtered,
                  selectedId: _creating ? null : selected?.id,
                  onSearch: (q) => setState(() => _query = q.toLowerCase()),
                  onSelect: (p) => setState(() {
                    _creating = false;
                    _selectedId = p.id;
                  }),
                  onCreate: () => setState(() {
                    _creating = true;
                    _selectedId = null;
                  }),
                ),
              ),
              const SizedBox(width: AdminSpace.x5),
              Expanded(
                child: _creating
                    ? _PartnerForm(
                        key: const ValueKey('create'),
                        partner: null,
                        onDone: (id) => setState(() {
                          _creating = false;
                          _selectedId = id;
                        }),
                      )
                    : selected != null
                    ? _PartnerForm(
                        key: ValueKey(selected.id),
                        partner: selected,
                        onDone: (_) {},
                      )
                    : const AdminEmptyState(
                        icon: Icons.storefront_outlined,
                        title: 'Pilih mitra',
                        subtitle:
                            'Pilih mitra di kiri untuk menyunting, atau tambah mitra baru.',
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Master list ──────────────────────────────────────────────────────────────

class _PartnerList extends StatelessWidget {
  const _PartnerList({
    required this.partners,
    required this.selectedId,
    required this.onSearch,
    required this.onSelect,
    required this.onCreate,
  });

  final List<Partner> partners;
  final String? selectedId;
  final ValueChanged<String> onSearch;
  final ValueChanged<Partner> onSelect;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminButton(
          label: 'Tambah mitra',
          icon: Icons.add,
          onPressed: onCreate,
        ),
        const SizedBox(height: AdminSpace.x3),
        TextField(
          onChanged: onSearch,
          style: AdminType.body,
          decoration: InputDecoration(
            hintText: 'Cari nama atau telepon',
            hintStyle: AdminType.body.copyWith(color: BaseColor.inkDim),
            prefixIcon: const Icon(
              Icons.search,
              size: 18,
              color: BaseColor.inkDim,
            ),
            filled: true,
            fillColor: BaseColor.surfaceAlt,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AdminSpace.x4,
              vertical: AdminSpace.x3,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              borderSide: const BorderSide(color: BaseColor.brand),
            ),
          ),
        ),
        const SizedBox(height: AdminSpace.x3),
        Expanded(
          child: partners.isEmpty
              ? const AdminEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Tidak ada mitra',
                )
              : AdminCard(
                  padding: const EdgeInsets.all(AdminSpace.x2),
                  child: ListView.builder(
                    itemCount: partners.length,
                    itemBuilder: (_, i) {
                      final p = partners[i];
                      final active = p.id == selectedId;
                      return Material(
                        color: active
                            ? BaseColor.brandSoft
                            : BaseColor.transparent,
                        borderRadius: BorderRadius.circular(AdminRadius.md),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AdminRadius.md),
                          onTap: () => onSelect(p),
                          child: Padding(
                            padding: const EdgeInsets.all(AdminSpace.x3),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        style: AdminType.bodyStrong,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        p.phone.isEmpty ? '—' : p.phone,
                                        style: AdminType.small,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AdminSpace.x2),
                                _ActiveBadge(active: p.isActive),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    return active
        ? const AdminStatusBadge(
            label: 'Aktif',
            icon: Icons.check_circle_outline,
            color: BaseColor.success,
            soft: BaseColor.successSoft,
          )
        : const AdminStatusBadge(
            label: 'Nonaktif',
            icon: Icons.pause_circle_outline,
            color: BaseColor.inkLo,
            soft: BaseColor.surfaceHi,
          );
  }
}

// ── Detail / edit form ───────────────────────────────────────────────────────

class _PartnerForm extends ConsumerStatefulWidget {
  const _PartnerForm({super.key, required this.partner, required this.onDone});

  /// Null ⇒ create mode.
  final Partner? partner;
  final ValueChanged<String> onDone;

  @override
  ConsumerState<_PartnerForm> createState() => _PartnerFormState();
}

class _PartnerFormState extends ConsumerState<_PartnerForm> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _category;
  late final TextEditingController _openHour;
  late final TextEditingController _closeHour;
  late final TextEditingController _description;
  late bool _isActive;

  bool _saving = false;
  String? _error;

  bool get _isCreate => widget.partner == null;

  @override
  void initState() {
    super.initState();
    final p = widget.partner;
    _name = TextEditingController(text: p?.name ?? '');
    _phone = TextEditingController(text: p?.phone ?? '');
    _category = TextEditingController(text: p?.category ?? '');
    _openHour = TextEditingController(text: p?.openHour ?? '');
    _closeHour = TextEditingController(text: p?.closeHour ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _category.dispose();
    _openHour.dispose();
    _closeHour.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama mitra wajib diisi.');
      return;
    }
    if (_isCreate && phone.isEmpty) {
      setState(() => _error = 'Nomor telepon wajib diisi untuk mitra baru.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final partnerRepo = ref.read(partnerRepoProvider);
    try {
      if (_isCreate) {
        final err = await _createWithLink(partnerRepo, name, phone);
        if (err != null) {
          if (!mounted) return;
          setState(() {
            _saving = false;
            _error = err;
          });
          return;
        }
      } else {
        // Edit: text fields + isActive only. Phone (the login link) is
        // read-only after create (ADR-0009).
        await partnerRepo.updatePartner(
          UpdatePartnerRequest(partner: _draft(widget.partner!)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan: $e';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _saving = false);
    final id = _isCreate ? '' : widget.partner!.id;
    widget.onDone(id);
    _toast('Mitra disimpan');
  }

  Partner _draft(Partner base) => base.copyWith(
    name: _name.text.trim(),
    category: _category.text.trim(),
    openHour: _openHour.text.trim(),
    closeHour: _closeHour.text.trim(),
    description: _description.text.trim(),
    isActive: _isActive,
  );

  /// Provisions a new Partner and links the merchant phone so it can sign in.
  /// Returns an error message on a guarded collision, else null (ADR-0009).
  Future<String?> _createWithLink(
    PartnerRepo partnerRepo,
    String name,
    String phone,
  ) async {
    final userRepo = ref.read(userRepoProvider);

    // Collision guard: a phone already linked to *another* partner is rejected;
    // a plain consumer phone is attached; an unknown phone mints a waiting
    // UserApp keyed by the phone.
    final existing = await userRepo.getUser(GetUserRequest(phone: phone));
    if (existing != null && (existing.partnerId?.isNotEmpty ?? false)) {
      return 'Nomor $phone sudah terhubung ke mitra lain.';
    }

    final created = await partnerRepo.createPartner(
      _draft(
        Partner(id: '', name: name, phone: phone, lastActiveTimeStamp: DateTime.now()),
      ),
    );

    final linked =
        (existing ??
                UserApp(
                  documentId: phone,
                  name: name,
                  phone: phone,
                  uid: '',
                ))
            .copyWith(partnerId: created.id);
    await userRepo.updateUser(PostUserRequest(user: linked));
    return null;
  }

  Future<void> _toggleActive() async {
    final p = widget.partner!;
    final deactivating = p.isActive;
    if (deactivating) {
      final ok = await _confirmDeactivate(p.name);
      if (ok != true) return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(partnerRepoProvider)
          .updatePartner(
            UpdatePartnerRequest(partner: p.copyWith(isActive: !p.isActive)),
          );
      if (!mounted) return;
      setState(() {
        _isActive = !p.isActive;
        _saving = false;
      });
      _toast(deactivating ? 'Mitra dinonaktifkan' : 'Mitra diaktifkan');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal mengubah status: $e';
      });
    }
  }

  Future<bool?> _confirmDeactivate(String name) => showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: BaseColor.surface,
      title: Text('Nonaktifkan mitra?', style: AdminType.h2),
      content: Text(
        '$name akan disembunyikan dari konsumen. Pesanan dan produk lama tetap '
        'utuh, dan mitra bisa diaktifkan kembali kapan saja.',
        style: AdminType.body,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Batal', style: AdminType.bodyStrong),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Nonaktifkan',
            style: AdminType.bodyStrong.copyWith(color: BaseColor.danger),
          ),
        ),
      ],
    ),
  );

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.partner;
    return AdminCard(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isCreate ? 'Mitra baru' : p!.name,
                    style: AdminType.h1,
                  ),
                ),
                if (!_isCreate) _ActiveBadge(active: _isActive),
              ],
            ),
            const SizedBox(height: AdminSpace.x5),
            AdminTextField(controller: _name, label: 'Nama mitra'),
            const SizedBox(height: AdminSpace.x4),
            // Phone is the login link: editable only at create (ADR-0009).
            if (_isCreate)
              AdminTextField(
                controller: _phone,
                label: 'Telepon (akun login mitra)',
                keyboardType: TextInputType.phone,
              )
            else
              _ReadOnlyField(label: 'Telepon (login)', value: p!.phone),
            const SizedBox(height: AdminSpace.x4),
            AdminTextField(controller: _category, label: 'Kategori'),
            const SizedBox(height: AdminSpace.x4),
            Row(
              children: [
                Expanded(
                  child: AdminTextField(
                    controller: _openHour,
                    label: 'Jam buka',
                  ),
                ),
                const SizedBox(width: AdminSpace.x4),
                Expanded(
                  child: AdminTextField(
                    controller: _closeHour,
                    label: 'Jam tutup',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AdminSpace.x4),
            AdminTextField(controller: _description, label: 'Deskripsi'),
            const SizedBox(height: AdminSpace.x5),
            if (_error != null) ...[
              Text(
                _error!,
                style: AdminType.small.copyWith(color: BaseColor.danger),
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
                if (!_isCreate)
                  AdminButton(
                    label: _isActive ? 'Nonaktifkan' : 'Aktifkan',
                    variant: _isActive
                        ? AdminButtonVariant.danger
                        : AdminButtonVariant.secondary,
                    onPressed: _saving ? null : _toggleActive,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AdminType.label),
        const SizedBox(height: AdminSpace.x2),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AdminSpace.x4,
            vertical: AdminSpace.x3 + 2,
          ),
          decoration: BoxDecoration(
            color: BaseColor.surfaceHi,
            borderRadius: BorderRadius.circular(AdminRadius.md),
            border: Border.all(color: BaseColor.border),
          ),
          child: Text(
            value.isEmpty ? '—' : value,
            style: AdminType.body.copyWith(color: BaseColor.inkLo),
          ),
        ),
      ],
    );
  }
}
