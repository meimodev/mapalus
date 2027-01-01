import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/settings/settings_controller.dart';
import 'package:mapalus_partner/app/modules/settings/shop_profile_screen.dart';

/// Partner settings: who this is, how the app works, help and signing out. Only the shop's card needs
/// a Partner ([settingsControllerProvider]). [_Options] shows in every mode and load state, so no
/// account is stranded behind a failing load. CONTEXT.md "Ganti layanan".
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMerchant = ref.watch(partnerModeProvider)?.isMerchant ?? false;
    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Pengaturan'),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          BaseSize.w20,
          BaseSize.h8,
          BaseSize.w20,
          BaseSize.h32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            isMerchant ? const _ShopCard() : const _AccountCard(),
            Gap.h24,
            const _Options(),
          ],
        ),
      ),
    );
  }
}

/// The shop, and the way to change it.
class _ShopCard extends ConsumerWidget {
  const _ShopCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(settingsControllerProvider)
      .when(
        data: (state) {
          final shop = state.partner!;
          final place = shop.location?.place ?? '';
          return Semantics(
            button: true,
            child: _Identity(
              image: shop.image,
              icon: Icons.storefront_rounded,
              name: shop.name,
              detail: place.isEmpty ? 'Alamat belum diisi' : place,
              warning: shop.point == null ? 'Titik di peta belum diatur' : null,
              onTap: () async {
                await context.pushNamed('shop-profile');
                // Without the message of a save that failed.
                if (context.mounted) ref.invalidate(settingsControllerProvider);
              },
            ),
          );
        },
        loading: () => const MSkeleton(height: 96, radius: 20),
        error: (error, _) => MCard(
          radius: 20.r,
          padding: EdgeInsets.all(BaseSize.w16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Gagal memuat data toko', style: context.text.bodyStrong),
              Gap.h4,
              Text(AppException.messageOf(error), style: context.text.small),
              Gap.h12,
              MButton(
                label: 'Coba lagi',
                variant: MButtonVariant.secondary,
                full: true,
                onPressed: () => ref.invalidate(settingsControllerProvider),
              ),
            ],
          ),
        ),
      );
}

/// Who is signed in, for a courier.
class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink(); // while signing out
    return _Identity(
      icon: Icons.local_shipping_rounded,
      name: user.name,
      detail: user.phone.isEmpty ? user.email : user.phone,
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    this.image = '',
    required this.icon,
    required this.name,
    required this.detail,
    this.warning,
    this.onTap,
  });

  final String image;

  /// Without an [image].
  final IconData icon;
  final String name;
  final String detail;
  final String? warning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MCard(
    onTap: onTap,
    radius: 20.r, // as ProfilGroup
    padding: EdgeInsets.all(BaseSize.w16),
    child: Row(
      children: [
        Container(
          width: BaseSize.w64,
          height: BaseSize.w64,
          clipBehavior: Clip.antiAlias,
          decoration: context.colors.tile(radius: BaseSize.radiusMd),
          child: image.contains('http')
              ? CustomImage(imageUrl: image)
              : Icon(icon, size: 28.sp, color: context.colors.brand),
        ),
        Gap.w16,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.displayMd.copyWith(
                  fontSize: 20.sp,
                  height: 24 / 20,
                ),
              ),
              Gap.h4,
              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
              if (warning case final warning?) ...[
                Gap.h4,
                Text(
                  warning,
                  style: context.text.caption.copyWith(
                    color: context.colors.warning,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (onTap != null) ...[
          Gap.w8,
          Icon(Icons.chevron_right_rounded, color: context.colors.inkLo),
        ],
      ],
    ),
  );
}

/// Ganti layanan (switch service), Tampilan, help, Keluar (sign out) and Hapus akun.
/// Always rendered regardless of mode or Partner-load state.
class _Options extends ConsumerStatefulWidget {
  const _Options();

  @override
  ConsumerState<_Options> createState() => _OptionsState();
}

class _OptionsState extends ConsumerState<_Options> {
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
                .readOrders(
                  GetOrdersRequest(
                    partnerId: partnerId,
                    statuses: {OrderStatus.placed, OrderStatus.accepted},
                    limit: 1,
                  ),
                );
      final kurir = await ref.read(kurirOrdersProvider.future);
      // delivered no longer blocks the switch: only the consumer (or the 24h
      // backstop) finishes a delivered order (ADR-0005), so waiting on it could
      // strand the partner. Guard narrows to placed/accepted.
      active =
          merchant.isNotEmpty ||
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
    // Outside kurir mode nobody expects the phone to ring for a delivery.
    if (ref.read(currentDriverProvider).value?.onDuty ?? false) {
      if (!mounted ||
          !await tryOrTell(
            context,
            () => ref.read(driverRepoProvider).setOnDuty(false),
          )) {
        return;
      }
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
    final leavesApp = Icon(
      Icons.open_in_new_rounded,
      size: 16.sp,
      color: context.colors.inkLo,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SignInMethods(),
        Gap.h24,
        const ProfilSectionLabel('Aplikasi'),
        ProfilGroup(
          children: [
            ProfilRow(
              icon: Icons.swap_horiz_rounded,
              label: 'Ganti layanan',
              detail: ref.watch(partnerModeProvider)?.label,
              onTap: _onSwitchMode,
            ),
            ProfilRow(
              icon: Icons.contrast_rounded,
              label: 'Tampilan',
              detail: ref.watch(currentThemeModeProvider).label,
              onTap: () => showThemeModeSheet(context),
            ),
          ],
        ),
        Gap.h24,
        const ProfilSectionLabel('Bantuan'),
        ProfilGroup(
          children: [
            ProfilRow(
              icon: Icons.chat_rounded,
              label: 'Hubungi kami',
              detail: 'Lewat WhatsApp',
              trailing: leavesApp,
              onTap: contactAdmin,
            ),
            ProfilRow(
              icon: Icons.description_rounded,
              label: 'Syarat Layanan',
              trailing: leavesApp,
              onTap: () => launchUrl(AppRepo.termsUrl),
            ),
            ProfilRow(
              icon: Icons.privacy_tip_rounded,
              label: 'Kebijakan Privasi',
              trailing: leavesApp,
              onTap: () => launchUrl(AppRepo.privacyUrl),
            ),
          ],
        ),
        Gap.h24,
        MButton(
          label: 'Keluar',
          variant: MButtonVariant.secondary,
          full: true,
          onPressed: () =>
              tryOrTell(context, ref.read(userRepoProvider).signOut),
        ),
        Gap.h8,
        MButton(
          label: 'Hapus akun',
          variant: MButtonVariant.tertiary,
          full: true,
          loading: _deleting,
          onPressed: _deleting ? null : _onDeleteAccount,
        ),
      ],
    );
  }
}
