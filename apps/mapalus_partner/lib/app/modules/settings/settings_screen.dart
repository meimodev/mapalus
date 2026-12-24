import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/settings/settings_controller.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';

/// Partner settings — one screen, branched by [PartnerMode]. The merchant
/// profile section only renders (and only watches [settingsControllerProvider],
/// which requires a Partner doc) for `foodGroceries`/`laundry`. The mode-escape
/// footer (Ganti layanan + Keluar + Hapus akun) is keyed off [partnerModeProvider] alone and
/// always renders, so driver/kurir accounts — which may have no Partner doc —
/// are never stranded behind a failing load. CONTEXT.md "Ganti layanan".
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(partnerModeProvider);
    final isMerchant = mode?.isMerchant ?? false;

    return ScreenWrapper(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Gap.h24,
            _buildHeader(context),
            Gap.h24,
            if (isMerchant) ...[const _MerchantProfileSection(), Gap.h24],
            const _ModeFooter(),
            Gap.h24,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            width: BaseSize.w40,
            height: BaseSize.w40,
            decoration: BoxDecoration(
              color: BaseColor.surface,
              borderRadius: BorderRadius.circular(BaseSize.radiusSm),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: BaseColor.foreground,
              size: 20,
            ),
          ),
        ),
        Gap.w12,
        Text('Pengaturan Partner', style: BaseTypography.heading),
      ],
    );
  }
}

/// Mode-escape footer — Ganti layanan (switch service) + Keluar (sign out) + Hapus akun.
/// Always rendered regardless of mode or Partner-load state.
class _ModeFooter extends ConsumerStatefulWidget {
  const _ModeFooter();

  @override
  ConsumerState<_ModeFooter> createState() => _ModeFooterState();
}

class _ModeFooterState extends ConsumerState<_ModeFooter> {
  bool _deleting = false;

  /// Mode switch — only allowed when no active orders remain (design footer:
  /// "Selesaikan dulu pesanan aktif"). Clearing mode redirects to the gate.
  /// For a dual-identity account the guard spans both roles: an unfinished
  /// merchant order *or* an unfinished kurir claim blocks the switch
  /// (CONTEXT.md "Dual identity"). The intercity `driver` mode is unguarded —
  /// no backing trip entity exists, so both clauses trivially pass.
  Future<void> _onSwitchMode() async {
    var active = false;
    final checked = await tryOrTell(context, () async {
      final partnerId = ref.read(currentUserProvider)?.partnerId;
      final merchant = partnerId == null
          ? const <OrderApp>[]
          : await ref
                .read(orderRepoProvider)
                .readOrders(GetOrdersRequest(partnerId: partnerId));
      final kurir = await ref.read(kurirOrdersProvider.future);
      // delivered no longer blocks the switch: only the consumer (or the 24h
      // backstop) finishes a delivered order (ADR-0005), so waiting on it could
      // strand the partner. Guard narrows to placed/accepted.
      active =
          merchant.any(
            (o) =>
                o.status == OrderStatus.placed ||
                o.status == OrderStatus.accepted,
          ) ||
          // A kurir claim the account still holds also blocks.
          kurir.any(
            (o) =>
                o.status == OrderStatus.claimed ||
                o.status == OrderStatus.inTransit,
          );
    });
    if (!checked) return;
    if (active) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Selesaikan dulu pesanan aktif sebelum ganti layanan.',
            ),
          ),
        );
      }
      return;
    }
    await ref.read(partnerModeProvider.notifier).clear();
    if (mounted) context.goNamed('mode-gate');
  }

  Future<void> _onDeleteAccount() async {
    final users = ref.read(userRepoProvider);
    final hasShop = ref.read(currentUserProvider)?.partnerId != null;
    final confirmed = await showMSheet<bool>(
      context: context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSheetHeader(
            title: 'Hapus akun?',
            subtitle:
                'Akun ini dihapus permanen, juga di aplikasi pelanggan Mapalus.'
                '${hasShop ? ' Jika tidak ada pengelola lain, toko kamu berhenti menerima pesanan.' : ''}',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
            child: MButton(
              label: 'Hapus permanen',
              variant: MButtonVariant.destructive,
              full: true,
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    await tryOrTell(context, () async {
      try {
        await users.deleteAccount();
      } on AppException catch (e) {
        // Signing out brings up the sign-in screen, where the message says why.
        if (e.code == 'login_again') await users.signOut();
        rethrow;
      }
    });
    if (mounted) setState(() => _deleting = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(kurirOrdersProvider, (_, _) {}); // kept loaded for the guard
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ButtonWidget(
          text: 'Ganti Layanan',
          backgroundColor: BaseColor.surface,
          textColor: BaseColor.foreground,
          onPressed: _onSwitchMode,
        ),
        Gap.h12,
        ButtonWidget(
          text: 'Keluar',
          backgroundColor: BaseColor.danger.withAlpha(20),
          textColor: BaseColor.danger,
          onPressed: () =>
              tryOrTell(context, ref.read(userRepoProvider).signOut),
        ),
        Gap.h12,
        MButton(
          label: 'Hapus akun',
          variant: MButtonVariant.tertiary,
          full: true,
          loading: _deleting,
          onPressed: _deleting ? null : _onDeleteAccount,
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            const TextButton(
              onPressed: contactAdmin,
              child: Text('Hubungi kami'),
            ),
            TextButton(
              onPressed: () => launchUrl(AppRepo.termsUrl),
              child: const Text('Syarat Layanan'),
            ),
            TextButton(
              onPressed: () => launchUrl(AppRepo.privacyUrl),
              child: const Text('Kebijakan Privasi'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Merchant-only profile editor — name, hours, location, image. Watches
/// [settingsControllerProvider], which requires a Partner doc; only mounted for
/// `foodGroceries`/`laundry`.
class _MerchantProfileSection extends ConsumerStatefulWidget {
  const _MerchantProfileSection();

  @override
  ConsumerState<_MerchantProfileSection> createState() =>
      _MerchantProfileSectionState();
}

class _MerchantProfileSectionState
    extends ConsumerState<_MerchantProfileSection> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _placeController = TextEditingController();

  String _openTime = "08:00";
  String _closeTime = "22:00";

  /// The store's map point (ongkir origin). `null` ⇒ "Belum diatur".
  /// See docs/adr/0010-partner-map-point-ongkir-origin.md.
  double? _latitude;
  double? _longitude;

  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _placeController.dispose();
    super.dispose();
  }

  void _initFromPartner(PartnerSettingsState state) {
    if (_initialized) return;
    final partner = state.partner;
    if (partner == null) return;

    _nameController.text = partner.name;
    _placeController.text = partner.location?.place ?? '';
    _openTime = partner.openHour.isNotEmpty ? partner.openHour : "08:00";
    _closeTime = partner.closeHour.isNotEmpty ? partner.closeHour : "22:00";
    final loc = partner.location;
    // Treat (0,0) as unset so the row reads "Belum diatur" and save is blocked.
    if (loc != null && !(loc.latitude == 0 && loc.longitude == 0)) {
      _latitude = loc.latitude;
      _longitude = loc.longitude;
    }
    _initialized = true;
  }

  bool get _hasPoint => _latitude != null && _longitude != null;

  Future<void> _pickPoint() async {
    final initial = _hasPoint
        ? Location(
            latitude: _latitude!,
            longitude: _longitude!,
            place: _placeController.text.trim(),
          )
        : null;
    final picked = await Navigator.of(context).push<Location>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(initialLocation: initial),
      ),
    );
    if (picked == null) return;
    // Take only the coordinates; the typed address (place) is the merchant's,
    // not the picker's "lat, long" string.
    setState(() {
      _latitude = picked.latitude;
      _longitude = picked.longitude;
    });
  }

  Future<void> _onSave() async {
    final controller = ref.read(settingsControllerProvider.notifier);
    await controller.save(
      name: _nameController.text.trim(),
      openHour: _openTime,
      closeHour: _closeTime,
      place: _placeController.text.trim(),
      latitude: _latitude ?? 0,
      longitude: _longitude ?? 0,
    );

    final state = ref.read(settingsControllerProvider);
    if (state.value?.isSaving == false && state.value?.errorMessage == null) {
      if (mounted) {
        context.pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(settingsControllerProvider);

    return asyncState.when(
      data: (state) {
        _initFromPartner(state);
        return LoadingWrapper(
          loading: state.isSaving || state.isUploadingImage,
          child: _buildContent(state),
        );
      },
      error: (error, _) => _buildError(context, error),
      loading: () => const Center(
        child: CircularProgressIndicator(color: BaseColor.accent),
      ),
    );
  }

  Widget _buildContent(PartnerSettingsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Profil', style: BaseTypography.label),
        Gap.h12,
        _buildProfileSection(state),
        Gap.h24,
        Text('Jam Operasional', style: BaseTypography.label),
        Gap.h12,
        _buildHoursSection(),
        Gap.h24,
        Text('Lokasi', style: BaseTypography.label),
        Gap.h12,
        _buildLocationSection(),
        Gap.h24,
        if (state.errorMessage != null) ...[
          _buildErrorBanner(state.errorMessage!),
          Gap.h16,
        ],
        ButtonWidget(
          text: 'Simpan Perubahan',
          enable: !state.isSaving,
          onPressed: _onSave,
        ),
      ],
    );
  }

  Widget _buildProfileSection(PartnerSettingsState state) {
    final partner = state.partner;
    final imageUrl = partner?.image ?? '';

    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        children: [
          ImagePickerWidget(
            currentImageUrl: imageUrl,
            onImagePicked: (file) {
              final controller = ref.read(settingsControllerProvider.notifier);
              controller.uploadImage(file);
            },
            width: BaseSize.w64,
            height: BaseSize.w64,
            enabled: !state.isUploadingImage,
            placeholder: const Icon(
              Icons.store_rounded,
              color: BaseColor.muted,
              size: 32,
            ),
          ),
          Gap.w16,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama Toko', style: BaseTypography.small.toMuted),
                Gap.h4,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: BaseSize.w12,
                    vertical: BaseSize.h8,
                  ),
                  decoration: BoxDecoration(
                    color: BaseColor.background,
                    borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                    border: Border.all(color: BaseColor.border),
                  ),
                  child: TextField(
                    controller: _nameController,
                    style: BaseTypography.bodyMedium,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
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

  Widget _buildHoursSection() {
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Column(
        children: [
          InputWidget.timePicker(
            label: 'Jam Buka',
            hint: 'Pilih jam buka',
            currentInputValue: _openTime,
            onChanged: (val) => setState(() => _openTime = val),
          ),
          Gap.h12,
          InputWidget.timePicker(
            label: 'Jam Tutup',
            hint: 'Pilih jam tutup',
            currentInputValue: _closeTime,
            onChanged: (val) => setState(() => _closeTime = val),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSection() {
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: BaseSize.w40,
            height: BaseSize.w40,
            decoration: BoxDecoration(
              color: BaseColor.accent.withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              size: 20,
              color: BaseColor.accent,
            ),
          ),
          Gap.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Alamat Toko', style: BaseTypography.bodyMedium),
                Gap.h8,
                TextField(
                  controller: _placeController,
                  style: BaseTypography.small,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Masukkan alamat toko',
                    hintStyle: BaseTypography.small.toMuted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: BaseColor.background,
                    isDense: true,
                    contentPadding: EdgeInsets.all(BaseSize.w12),
                  ),
                ),
                Gap.h16,
                _buildMapPointRow(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The store's map point — the ongkir origin. Required; distinct from the
  /// typed address above. See docs/adr/0010-partner-map-point-ongkir-origin.md.
  Widget _buildMapPointRow() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Titik lokasi (ongkir)', style: BaseTypography.bodyMedium),
              Gap.h4,
              Text(
                _hasPoint
                    ? '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
                    : 'Belum diatur',
                style: _hasPoint
                    ? BaseTypography.small
                    : BaseTypography.small.toMuted,
              ),
            ],
          ),
        ),
        Gap.w12,
        TextButton.icon(
          onPressed: _pickPoint,
          icon: const Icon(Icons.map_outlined, size: 18),
          label: Text(_hasPoint ? 'Ubah' : 'Pilih di peta'),
          style: TextButton.styleFrom(foregroundColor: BaseColor.accent),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 48,
          color: BaseColor.danger,
        ),
        Gap.h16,
        Text(
          'Gagal memuat data',
          style: BaseTypography.bodyMedium.copyWith(color: BaseColor.danger),
        ),
        Gap.h8,
        Text(
          AppException.messageOf(error),
          style: BaseTypography.small.toMuted,
        ),
        Gap.h16,
        ButtonWidget(
          text: 'Coba Lagi',
          onPressed: () => ref.invalidate(settingsControllerProvider),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.danger.withAlpha(30),
        borderRadius: BorderRadius.circular(BaseSize.radiusSm),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: BaseColor.danger,
            size: 18,
          ),
          Gap.w8,
          Expanded(child: Text(message, style: BaseTypography.small.toDanger)),
        ],
      ),
    );
  }
}
