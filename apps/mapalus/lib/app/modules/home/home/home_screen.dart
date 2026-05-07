import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

/// Home tab — matches the reference design from main-screen.html
///
/// Layout:
/// - Sticky header with greeting, user name, location, notification bell
/// - Active order card (conditionally shown)
/// - Services list (Makanan, Sembako, Laundry, Antar Kota)
/// - Recent orders
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(homeProvider);
    final state = asyncState.value;
    final user = state?.user;

    return Scaffold(
      backgroundColor: BaseColor.background,
      body: CustomScrollView(
        slivers: [
          // ── Sticky Header ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: BaseColor.background,
              padding: EdgeInsets.fromLTRB(
                BaseSize.w20,
                MediaQuery.of(context).padding.top + BaseSize.h24,
                BaseSize.w20,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Pengguna',
                          style: BaseTypography.display,
                        ),
                        Gap.h4,
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 13,
                              color: BaseColor.accent,
                            ),
                            const SizedBox(width: 6),
                            Text('Manado', style: BaseTypography.small),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Notification bell
                  _NotificationBell(),
                ],
              ),
            ),
          ),

          // ── Active Order Card ────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSize.w20,
                BaseSize.h16,
                BaseSize.w20,
                0,
              ),
              child: _ActiveOrderCard(),
            ),
          ),

          // ── Services Section ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSize.w20,
                BaseSize.h20,
                BaseSize.w20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(bottom: BaseSize.h12),
                    child: Text('LAYANAN', style: BaseTypography.label),
                  ),
                  _ServiceRow(
                    icon: Icons.coffee_rounded,
                    iconColor: BaseColor.accent,
                    title: 'Makanan',
                    subtitle: 'Restoran & warung terdekat',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: BaseColor.muted,
                    ),
                    onTap: () => context.pushNamed(
                      'ordering-flow',
                      queryParameters: {'type': 'food'},
                    ),
                    showBorder: true,
                  ),
                  _ServiceRow(
                    icon: Icons.shopping_bag_rounded,
                    iconColor: BaseColor.success,
                    title: 'Sembako',
                    subtitle: 'Belanja kebutuhan harian',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: BaseColor.muted,
                    ),
                    onTap: () => context.pushNamed(
                      'ordering-flow',
                      queryParameters: {'type': 'grocery'},
                    ),
                    showBorder: true,
                  ),
                  _ServiceRow(
                    icon: Icons.access_time_rounded,
                    iconColor: BaseColor.muted,
                    title: 'Laundry',
                    subtitle: 'Cuci, setrika, antar',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: BaseColor.mutedPill,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Segera', style: BaseTypography.tab.toMuted),
                    ),
                    onTap: () {},
                    showBorder: true,
                  ),
                  _ServiceRow(
                    icon: Icons.directions_car_rounded,
                    iconColor: BaseColor.accent,
                    title: 'Antar Kota',
                    subtitle: 'Booking advance, harga tetap',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: BaseColor.mutedPill,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Segera', style: BaseTypography.tab.toMuted),
                    ),
                    onTap: () {},
                    showBorder: false,
                  ),
                ],
              ),
            ),
          ),

          // ── Recent Orders Section ────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSize.w20,
                BaseSize.h20,
                BaseSize.w20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TERAKHIR', style: BaseTypography.label),
                      GestureDetector(
                        onTap: () => context.pushNamed(Routes.orders),
                        child: Text(
                          'Lihat semua',
                          style: BaseTypography.small.toAccent.w600,
                        ),
                      ),
                    ],
                  ),
                  Gap.h12,
                  const _RecentOrderRow(
                    title: 'Belum ada pesanan',
                    subtitle: 'Pesan sekarang untuk mulai',
                    price: '',
                    showBorder: false,
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom padding for nav bar ───────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 92)),

          // ── User account action ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
              child: GestureDetector(
                onTap: () async {
                  if (user == null) {
                    await context.pushNamed(Routes.signing);
                    ref.read(homeProvider.notifier).notifyUserHasChanged();
                    return;
                  }
                  await showSimpleConfirmationDialogWidget(
                    context: context,
                    action: "keluar dari akun ini",
                    onPressedPositive: () =>
                        ref.read(homeProvider.notifier).onPressedSignOut(),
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
                    borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        user == null
                            ? Icons.login_rounded
                            : Icons.logout_rounded,
                        color: user == null
                            ? BaseColor.accent
                            : BaseColor.danger,
                        size: 20,
                      ),
                      SizedBox(width: BaseSize.w12),
                      Expanded(
                        child: Text(
                          user == null
                              ? 'Masuk ke akun'
                              : 'Keluar (${user.phone})',
                          style: BaseTypography.bodyMedium.copyWith(
                            color: user == null
                                ? BaseColor.accent
                                : BaseColor.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Private widgets
// ═══════════════════════════════════════════════════════════════════════════

/// Active order card — shown at top when user has an active order
class _ActiveOrderCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // TODO: Wire up to real active order data
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        border: Border.all(color: BaseColor.border),
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('PESANAN AKTIF', style: BaseTypography.label),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: BaseColor.accentPill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Diantar', style: BaseTypography.tab.toAccent),
              ),
            ],
          ),
          Gap.h8,
          Text('Bakso MANTAP 99', style: BaseTypography.bodyMedium),
          Gap.h4,
          Text(
            '2× Bakso Urat, 1× Mie Ayam, 1× Es Teh',
            style: BaseTypography.small,
          ),
          Gap.h8,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Estimasi 12 menit',
                style: BaseTypography.small.toSuccess.w500,
              ),
              Text('Lacak →', style: BaseTypography.body.toAccent.w500),
            ],
          ),
        ],
      ),
    );
  }
}

/// A row item in the services list
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    required this.showBorder,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
        decoration: BoxDecoration(
          border: showBorder
              ? const Border(
                  bottom: BorderSide(color: BaseColor.border, width: 1),
                )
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
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: BaseTypography.bodyMedium),
                  const SizedBox(height: 1),
                  Text(subtitle, style: BaseTypography.small),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// A compact row for recent orders
class _RecentOrderRow extends StatelessWidget {
  const _RecentOrderRow({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.showBorder,
  });

  final String title;
  final String subtitle;
  final String price;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
      decoration: BoxDecoration(
        border: showBorder
            ? const Border(
                bottom: BorderSide(color: BaseColor.border, width: 1),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: BaseTypography.body.w500),
              if (price.isNotEmpty) Text(price, style: BaseTypography.mono),
            ],
          ),
          Gap.h4,
          Text(subtitle, style: BaseTypography.small),
        ],
      ),
    );
  }
}

/// Notification bell with unread counter badge
class _NotificationBell extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCountAsync = ref.watch(unreadNotificationCountProvider);
    final unreadCount = unreadCountAsync.value ?? 0;

    return GestureDetector(
      onTap: () => context.pushNamed(Routes.notifications),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 22,
            color: BaseColor.muted,
          ),
          if (unreadCount > 0)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: const BoxDecoration(
                  color: BaseColor.danger,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : unreadCount.toString(),
                  style: BaseTypography.tab.toWhite,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
