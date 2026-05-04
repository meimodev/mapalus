import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_controller.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(accountSettingsProvider);
    final state = asyncState.value;
    final user = state?.user;

    return LoadingWrapper(
      loading: state?.loading ?? true,
      child: Scaffold(
        backgroundColor: BaseColor.background,
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  BaseSize.w20,
                  MediaQuery.of(context).padding.top + BaseSize.h24,
                  BaseSize.w20,
                  BaseSize.h24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Profile Header ────────────────────────────────────────
                    Text('Profil', style: BaseTypography.display.toAccent),
                    Gap.h20,
                    _ProfileHeader(user: user),

                    Gap.h28,

                    // ── Akun Saya Section ──────────────────────────────────────
                    Padding(
                      padding: EdgeInsets.only(bottom: BaseSize.h12),
                      child: Text('AKUN SAYA', style: BaseTypography.label),
                    ),
                    _MenuRow(
                      icon: Icons.person_outline_rounded,
                      title: 'Nama',
                      subtitle: user?.name ?? '-',
                    ),
                    _MenuRow(
                      icon: Icons.phone_outlined,
                      title: 'Nomor Telepon',
                      subtitle: user?.phone ?? '-',
                      showBorder: false,
                    ),

                    if (user == null) ...[
                      Gap.h20,
                      _SignInPrompt(
                        onTap: () async {
                          await context.pushNamed(Routes.signing);
                          ref.invalidate(accountSettingsProvider);
                        },
                      ),
                    ],

                    Gap.h28,

                    // ── Lainnya Section ────────────────────────────────────────
                    Padding(
                      padding: EdgeInsets.only(bottom: BaseSize.h12),
                      child: Text('LAINNYA', style: BaseTypography.label),
                    ),
                    const _MenuRow(
                      icon: Icons.help_outline_rounded,
                      title: 'Pusat Bantuan',
                      subtitle: 'Segera hadir',
                    ),
                    _MenuRow(
                      icon: Icons.info_outline_rounded,
                      title: 'Versi Aplikasi',
                      subtitle: state?.currentVersion ?? '-',
                      showBorder: false,
                    ),

                    if (user != null) ...[
                      Gap.h28,

                      // ── Sign Out ──────────────────────────────────────────
                      GestureDetector(
                        onTap: () async {
                          await showSimpleConfirmationDialogWidget(
                            context: context,
                            action: 'keluar dari akun ini',
                            onPressedPositive: () {
                              ref
                                  .read(accountSettingsProvider.notifier)
                                  .onPressedSignOut();
                            },
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: BaseSize.w16,
                            vertical: BaseSize.h12,
                          ),
                          decoration: BoxDecoration(
                            color: BaseColor.surface,
                            border: Border.all(color: BaseColor.border),
                            borderRadius:
                                BorderRadius.circular(BaseSize.radiusMd),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.logout_rounded,
                                color: BaseColor.danger,
                                size: 20,
                              ),
                              SizedBox(width: BaseSize.w12),
                              Expanded(
                                child: Text(
                                  'Keluar',
                                  style: BaseTypography.bodyMedium.toDanger,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      Gap.h12,

                      // ── Delete Account ────────────────────────────────────
                      GestureDetector(
                        onTap: () async {
                          await showSimpleConfirmationDialogWidget(
                            context: context,
                            action: 'menghapus akun ini secara permanen',
                            onPressedPositive: () {
                              ref
                                  .read(accountSettingsProvider.notifier)
                                  .onPressedDeleteAccount(user.phone);
                            },
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: BaseSize.w16,
                            vertical: BaseSize.h12,
                          ),
                          decoration: BoxDecoration(
                            color: BaseColor.surface,
                            border: Border.all(color: BaseColor.border),
                            borderRadius:
                                BorderRadius.circular(BaseSize.radiusMd),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                color: BaseColor.danger,
                                size: 20,
                              ),
                              SizedBox(width: BaseSize.w12),
                              Expanded(
                                child: Text(
                                  'Hapus Akun',
                                  style: BaseTypography.bodyMedium.toDanger,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Bottom spacing for nav bar ──────────────────────────────────
            SizedBox(height: 72 + MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final UserApp? user;

  @override
  Widget build(BuildContext context) {
    final initials = user?.name.isNotEmpty == true
        ? user!.name
            .split(' ')
            .where((s) => s.isNotEmpty)
            .map((s) => s[0])
            .take(2)
            .join()
            .toUpperCase()
        : '?';

    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: BaseColor.accentSubtle,
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            ),
            child: Center(
              child: Text(
                initials,
                style: BaseTypography.heading.toAccent,
              ),
            ),
          ),
          SizedBox(width: BaseSize.w16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? 'Pengguna',
                  style: BaseTypography.display.customHeight(1.2),
                ),
                Gap.h4,
                Text(
                  user?.phone ?? 'Masuk untuk melihat profil',
                  style: BaseTypography.small.toMuted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w16,
          vertical: BaseSize.h12,
        ),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          border: Border.all(color: BaseColor.border),
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.login_rounded,
              color: BaseColor.accent,
              size: 20,
            ),
            SizedBox(width: BaseSize.w12),
            Expanded(
              child: Text(
                'Masuk ke akun',
                style: BaseTypography.bodyMedium.toAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.showBorder = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
        decoration: BoxDecoration(
          border: showBorder
              ? const Border(bottom: BorderSide(color: BaseColor.border, width: 1))
              : null,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: BaseColor.accentSubtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: BaseColor.muted),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: BaseTypography.bodyMedium),
          ),
          Text(subtitle, style: BaseTypography.small),
        ],
      ),
    );
  }
}
