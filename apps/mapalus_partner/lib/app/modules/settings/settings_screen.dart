import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/auth/partner_auth_notifier.dart';
import 'package:mapalus_partner/app/modules/settings/settings_controller.dart';
import 'package:mapalus_partner/app/modules/settings/settings_state.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _placeController = TextEditingController();

  TimeOfDay _openTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _closeTime = const TimeOfDay(hour: 22, minute: 0);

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
    _openTime = _parseTime(partner.openHour) ?? const TimeOfDay(hour: 8, minute: 0);
    _closeTime = _parseTime(partner.closeHour) ?? const TimeOfDay(hour: 22, minute: 0);
    _initialized = true;
  }

  TimeOfDay? _parseTime(String time) {
    if (time.isEmpty) return null;
    final parts = time.split(':');
    final h = int.tryParse(parts.first);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null) return null;
    return TimeOfDay(hour: h, minute: m ?? 0);
  }

  String _formatTime(TimeOfDay tod) {
    final h = tod.hour.toString().padLeft(2, '0');
    final m = tod.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickOpenTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _openTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: const TimePickerThemeData(
            backgroundColor: BaseColor.surface,
            dialHandColor: BaseColor.accent,
            hourMinuteColor: BaseColor.accent,
            dayPeriodColor: BaseColor.accentSubtle,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _openTime = picked);
    }
  }

  Future<void> _pickCloseTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _closeTime,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: const TimePickerThemeData(
            backgroundColor: BaseColor.surface,
            dialHandColor: BaseColor.accent,
            hourMinuteColor: BaseColor.accent,
            dayPeriodColor: BaseColor.accentSubtle,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _closeTime = picked);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;

    final controller = ref.read(settingsControllerProvider.notifier);
    await controller.uploadImage(File(picked.path));
  }

  Future<void> _onSave() async {
    final controller = ref.read(settingsControllerProvider.notifier);
    await controller.save(
      name: _nameController.text.trim(),
      openHour: _formatTime(_openTime),
      closeHour: _formatTime(_closeTime),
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
            text: 'Keluar',
            backgroundColor: BaseColor.danger.withAlpha(20),
            textColor: BaseColor.danger,
            enable: !state.isSaving,
            onPressed: () async {
              await ref
                  .read(partnerAuthProvider.notifier)
                  .signOut();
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
          GestureDetector(
            onTap: state.isUploadingImage ? null : _pickImage,
            child: Stack(
              children: [
                Container(
                  width: BaseSize.w64,
                  height: BaseSize.w64,
                  clipBehavior: Clip.hardEdge,
                  decoration: BoxDecoration(
                    color: BaseColor.background,
                    borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                  ),
                  child: imageUrl.isNotEmpty
                      ? CustomImage(imageUrl: imageUrl)
                      : const Icon(
                          Icons.store_rounded,
                          color: BaseColor.muted,
                          size: 32,
                        ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: BaseColor.accent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: BaseColor.background,
                      size: 14,
                    ),
                  ),
                ),
              ],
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
          _buildTimeRow(
            icon: Icons.login_rounded,
            iconColor: BaseColor.success,
            label: 'Jam Buka',
            time: _openTime,
            onTap: _pickOpenTime,
          ),
          Gap.h12,
          _buildTimeRow(
            icon: Icons.logout_rounded,
            iconColor: BaseColor.danger,
            label: 'Jam Tutup',
            time: _closeTime,
            onTap: _pickCloseTime,
          ),
        ],
      ),
    );
  }

  Widget _buildTimeRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: BaseSize.w40,
            height: BaseSize.w40,
            decoration: BoxDecoration(
              color: iconColor.withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          Gap.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: BaseTypography.bodyMedium),
                Gap.h4,
                Text(
                  time.format(context),
                  style: BaseTypography.body.toAccent.bold,
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: BaseColor.muted,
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
          const Icon(Icons.error_outline_rounded, size: 48, color: BaseColor.danger),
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
          Expanded(
            child: Text(message, style: BaseTypography.small.toDanger),
          ),
        ],
      ),
    );
  }
}
