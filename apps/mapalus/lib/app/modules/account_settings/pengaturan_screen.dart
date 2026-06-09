import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_controller.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Pengaturan. Maps to `screens-pesanan-profil.jsx` ScrSettings.
/// Mostly static rows; sign-out is wired to the real controller.
class PengaturanScreen extends ConsumerWidget {
  const PengaturanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version =
        ref.watch(accountSettingsProvider).value?.currentVersion ?? '-';

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Pengaturan'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          const ProfilSectionLabel('Aplikasi'),
          ProfilGroup(
            children: [
              const ProfilRow(
                icon: Icons.language_rounded,
                label: 'Bahasa',
                detail: 'Indonesia',
              ),
              const ProfilRow(
                icon: Icons.location_on_rounded,
                label: 'Wilayah',
                detail: 'Manado, Sulut',
              ),
              ProfilRow(
                icon: Icons.notifications_rounded,
                label: 'Notifikasi',
                detail: 'Lihat pengaturan',
                onTap: () => context.pushNamed(Routes.accountNotifications),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          const ProfilSectionLabel('Keamanan'),
          const ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.password_rounded,
                label: 'Ubah PIN',
                detail: '6 digit',
              ),
              ProfilRow(
                icon: Icons.phonelink_lock_rounded,
                label: 'Verifikasi 2 langkah',
                detail: 'Aktif via SMS',
              ),
              ProfilRow(
                icon: Icons.devices_rounded,
                label: 'Sesi & perangkat',
                detail: '2 perangkat aktif',
              ),
            ],
          ),
          SizedBox(height: 16.h),
          const ProfilSectionLabel('Tentang'),
          ProfilGroup(
            children: [
              const ProfilRow(
                icon: Icons.description_rounded,
                label: 'Syarat & ketentuan',
              ),
              const ProfilRow(
                icon: Icons.privacy_tip_rounded,
                label: 'Kebijakan privasi',
              ),
              ProfilRow(
                icon: Icons.info_rounded,
                label: 'Versi aplikasi',
                detail: version,
                showChevron: false,
              ),
            ],
          ),
          SizedBox(height: 20.h),
          MButton(
            full: true,
            variant: MButtonVariant.tertiary,
            label: 'Keluar dari akun',
            onPressed: () async {
              await showSimpleConfirmationDialogWidget(
                context: context,
                action: 'keluar dari akun ini',
                onPressedPositive: () {
                  ref.read(accountSettingsProvider.notifier).onPressedSignOut();
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
