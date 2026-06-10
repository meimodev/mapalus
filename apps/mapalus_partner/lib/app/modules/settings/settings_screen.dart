import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/auth/partner_auth_notifier.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/settings/settings_controller.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';
import 'package:mapalus_partner/app/modules/super_admin/admin_access.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _placeController = TextEditingController();

  String _openTime = "08:00";
  String _closeTime = "22:00";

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
    _initialized = true;
  }

  /// Mode switch — only allowed when no active orders remain (design footer:
  /// "Selesaikan dulu pesanan aktif"). Clearing mode redirects to the gate.
  /// For a dual-identity account the guard spans both roles: an unfinished
  /// merchant order *or* an unfinished kurir claim blocks the switch
  /// (CONTEXT.md "Dual identity").
  Future<void> _onSwitchMode() async {
    final orders = ref.read(ordersProvider).allOrders;
    // delivered no longer blocks the switch: only the consumer (or the 24h
    // backstop) finishes a delivered order (ADR-0005), so waiting on it could
    // strand the partner. Guard narrows to placed/accepted.
    final hasActiveMerchant = orders.any(
      (o) => o.status == OrderStatus.placed || o.status == OrderStatus.accepted,
    );
    // A kurir claim the account still holds (claimed/inTransit) also blocks.
    final kurirOrders = ref.read(kurirOrdersProvider).value ?? const [];
    final hasActiveClaim = kurirOrders.any(
      (o) =>
          o.status == OrderStatus.claimed || o.status == OrderStatus.inTransit,
    );
    if (hasActiveMerchant || hasActiveClaim) {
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

  Future<void> _onSave() async {
    final controller = ref.read(settingsControllerProvider.notifier);
    await controller.save(
      name: _nameController.text.trim(),
      openHour: _openTime,
      closeHour: _closeTime,
      place: _placeController.text.trim(),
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

    return ScreenWrapper(
      child: asyncState.when(
        data: (state) {
          _initFromPartner(state);

          return LoadingWrapper(
            loading: state.isSaving || state.isUploadingImage,
            child: _buildContent(context, ref, state),
          );
        },
        error: (error, _) => _buildError(context, error),
        loading: () => const Center(
          child: CircularProgressIndicator(color: BaseColor.accent),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    PartnerSettingsState state,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          _buildHeader(context),
          Gap.h24,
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
          Gap.h12,
          ButtonWidget(
            text: 'Ganti Layanan',
            backgroundColor: BaseColor.surface,
            textColor: BaseColor.foreground,
            enable: !state.isSaving,
            onPressed: _onSwitchMode,
          ),
          Gap.h12,
          if (isCurrentAccountAdmin()) ...[
            ButtonWidget(
              text: 'Verifikasi Kurir',
              backgroundColor: BaseColor.surface,
              textColor: BaseColor.foreground,
              enable: !state.isSaving,
              onPressed: () => context.pushNamed('admin-drivers'),
            ),
            Gap.h12,
          ],
          ButtonWidget(
            text: 'Keluar',
            backgroundColor: BaseColor.danger.withAlpha(20),
            textColor: BaseColor.danger,
            enable: !state.isSaving,
            onPressed: () async {
              await ref.read(partnerAuthProvider.notifier).signOut();
            },
          ),
          Gap.h24,
        ],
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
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
          Text(error.toString(), style: BaseTypography.small.toMuted),
          Gap.h16,
          ButtonWidget(
            text: 'Coba Lagi',
            onPressed: () => ref.invalidate(settingsControllerProvider),
          ),
        ],
      ),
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
