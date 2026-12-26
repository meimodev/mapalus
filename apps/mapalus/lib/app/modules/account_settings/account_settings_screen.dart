import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_controller.dart';
import 'package:mapalus/app/modules/account_settings/widgets/link_login_sheet.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil hub — bottom-tab anchor. Maps to `screens-flows.jsx` ScrProfile.
class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(userRepoProvider);
    final router = GoRouter.of(context);
    await tryOrTell(context, () async {
      try {
        await repo.deleteAccount();
      } on AppException catch (e) {
        if (e.code == 'login_again') {
          await repo.signOut();
          unawaited(router.pushNamed(Routes.signing));
        }
        rethrow;
      }
    });
  }

  /// The person comes back here after opening the link in the email, or asks for a new one.
  Future<void> _checkEmail(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = ref.read(authRepoProvider);
    final users = ref.read(userRepoProvider);
    await tryOrTell(context, () async {
      final verified = await auth.checkEmailVerified();
      if (verified) {
        await users.reload();
      } else {
        await auth.sendEmailVerification();
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            verified
                ? 'Email terverifikasi'
                : 'Buka tautan di email verifikasi yang baru kami kirim, '
                      'lalu ketuk lagi di sini',
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final account = ref.watch(currentSessionProvider).account;
    final version =
        ref.watch(accountSettingsProvider).value?.currentVersion ?? '-';
    final addresses = user == null
        ? 0
        : ref.watch(userAddressesProvider(user.id)).value?.length ?? 0;
    final vouchers = user == null
        ? 0
        : ref.watch(userVouchersProvider(user.id)).value?.length ?? 0;

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16.w,
          MediaQuery.of(context).padding.top + 12.h,
          16.w,
          96.h,
        ),
        children: [
          // ── Large title ─────────────────────────────────────
          Padding(
            padding: EdgeInsets.only(left: 4.w, bottom: 16.h),
            child: Text('Profil', style: BaseTypography.displayMd),
          ),

          // ── Profile card → Edit ─────────────────────────────
          MCard(
            onTap: user == null
                ? () => context.pushNamed(Routes.signing)
                : () => context.pushNamed(Routes.accountEdit),
            padding: EdgeInsets.all(16.w),
            child: Row(
              children: [
                _Avatar(name: user?.name),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'Masuk ke akun',
                        style: BaseTypography.bodyLg.copyWith(
                          color: BaseColor.inkHi,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        user == null
                            ? 'Daftar atau masuk untuk mulai'
                            : user.phone.isEmpty
                            ? user.email
                            : user.phone,
                        style: BaseTypography.caption.copyWith(
                          color: BaseColor.inkLo,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18.sp,
                  color: BaseColor.inkLo,
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          // ── Akun ────────────────────────────────────────────
          const ProfilSectionLabel('Akun'),
          ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.location_on_rounded,
                label: 'Alamat tersimpan',
                detail: addresses == 0 ? null : '$addresses alamat',
                onTap: () => context.pushNamed(Routes.accountAddresses),
              ),
              ProfilRow(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Metode pembayaran',
                onTap: () => context.pushNamed(Routes.accountPaymentMethods),
              ),
              ProfilRow(
                icon: Icons.confirmation_number_rounded,
                label: 'Voucher saya',
                detail: vouchers == 0 ? null : '$vouchers aktif',
                onTap: () {
                  ref.invalidate(userVouchersProvider);
                  context.pushNamed(Routes.accountVouchers);
                },
              ),
              ProfilRow(
                icon: Icons.notifications_rounded,
                label: 'Notifikasi',
                onTap: () => context.pushNamed(Routes.accountNotifications),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // ── Cara masuk ──────────────────────────────────────
          if (user != null && account != null) ...[
            const ProfilSectionLabel('Cara masuk'),
            ProfilGroup(
              children: [
                ProfilRow(
                  icon: Icons.phone_rounded,
                  label: 'Nomor HP',
                  detail: account.phone.isEmpty
                      ? 'Hubungkan nomor HP'
                      : account.phone,
                  onTap: account.phone.isEmpty
                      ? () => showLinkLoginSheet(context, byPhone: true)
                      : null,
                ),
                ProfilRow(
                  icon: Icons.mail_outline_rounded,
                  label: 'Email',
                  detail: account.email.isEmpty
                      ? 'Hubungkan email'
                      : account.emailVerified
                      ? account.email
                      : '${account.email} · belum diverifikasi',
                  onTap: account.email.isEmpty
                      ? () => showLinkLoginSheet(context, byPhone: false)
                      : account.emailVerified
                      ? null
                      : () => _checkEmail(context, ref),
                ),
              ],
            ),
            SizedBox(height: 16.h),
          ],

          // ── Aplikasi ────────────────────────────────────────
          const ProfilSectionLabel('Aplikasi'),
          ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.settings_rounded,
                label: 'Pengaturan aplikasi',
                detail: 'Versi $version',
                onTap: () => context.pushNamed(Routes.accountSettings),
              ),
              const ProfilRow(
                icon: Icons.chat_outlined,
                label: 'Hubungi kami',
                detail: 'WhatsApp',
                onTap: contactAdmin,
              ),
              ProfilRow(
                icon: Icons.description_outlined,
                label: 'Syarat Layanan',
                onTap: () => launchUrl(AppRepo.termsUrl),
              ),
              ProfilRow(
                icon: Icons.privacy_tip_outlined,
                label: 'Kebijakan Privasi',
                onTap: () => launchUrl(AppRepo.privacyUrl),
              ),
            ],
          ),

          if (user != null) ...[
            SizedBox(height: 20.h),
            MButton(
              full: true,
              variant: MButtonVariant.tertiary,
              label: 'Keluar',
              onPressed: () async {
                await showSimpleConfirmationDialogWidget(
                  context: context,
                  action: 'keluar dari akun ini',
                  onPressedPositive: () =>
                      tryOrTell(context, ref.read(userRepoProvider).signOut),
                );
              },
            ),
            SizedBox(height: 4.h),
            TextButton(
              onPressed: () async {
                await showSimpleConfirmationDialogWidget(
                  context: context,
                  action: 'menghapus akun ini secara permanen',
                  onPressedPositive: () => _deleteAccount(context, ref),
                );
              },
              child: Text(
                'Hapus akun',
                style: BaseTypography.caption.copyWith(color: BaseColor.danger),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final initials = (name != null && name!.trim().isNotEmpty)
        ? name!
              .split(' ')
              .where((s) => s.isNotEmpty)
              .map((s) => s[0])
              .take(2)
              .join()
              .toUpperCase()
        : '?';

    return Container(
      width: 56.w,
      height: 56.w,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BaseColor.brand, BaseColor.brandLo],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: BaseTypography.h3.copyWith(
          color: BaseColor.onBrand,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
