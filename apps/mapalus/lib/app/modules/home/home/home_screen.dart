import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Home tab — Mapalus Revamp screens.html (ScrHome).
///
/// Layout:
/// - Header: location pill (`Antar ke ...`) + notification bell.
/// - Editorial greeting (Fraunces 300, brand-coloured first name).
/// - Four service cards: Makanan, Belanja, Laundry, Antar Kota.
/// - "Pesan lagi" recap section (recent activity, single quiet row group).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(homeProvider);
    final user = asyncState.value?.user;
    final greeting = _greeting();
    final firstName = (user?.name ?? 'Kawan').split(' ').first;

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: 120.h),
          children: [
            _Header(),
            SizedBox(height: 32.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: RichText(
                text: TextSpan(
                  style: BaseTypography.displayLg.copyWith(
                    fontSize: 32.sp,
                    height: 36 / 32,
                    letterSpacing: -1.2,
                  ),
                  children: [
                    TextSpan(text: '$greeting,\n'),
                    TextSpan(
                      text: '$firstName.',
                      style: const TextStyle(color: BaseColor.brand),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 10.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Text(
                'Mau pesan apa hari ini?',
                style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
              ),
            ),
            SizedBox(height: 28.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                children: [
                  MServiceCard(
                    icon: Icons.restaurant_rounded,
                    label: 'Makanan',
                    subtitle: 'Khas Manado & sekitar',
                    onTap: () => context.pushNamed(
                      'ordering-flow',
                      queryParameters: {'type': 'food'},
                    ),
                  ),
                  SizedBox(height: 10.h),
                  MServiceCard(
                    icon: Icons.shopping_basket_rounded,
                    label: 'Belanja',
                    subtitle: 'Sembako & kebutuhan',
                    onTap: () => context.pushNamed(
                      'ordering-flow',
                      queryParameters: {'type': 'grocery'},
                    ),
                  ),
                  SizedBox(height: 10.h),
                  MServiceCard(
                    icon: Icons.dry_cleaning_rounded,
                    label: 'Laundry',
                    subtitle: 'Cuci, jemput, antar',
                    onTap: () => context.pushNamed(
                      'ordering-flow',
                      queryParameters: {'type': 'laundry'},
                    ),
                  ),
                  SizedBox(height: 10.h),
                  MServiceCard(
                    icon: Icons.directions_car_rounded,
                    label: 'Antar Kota',
                    subtitle: 'Manado · Tomohon · Bitung',
                    onTap: () => context.pushNamed(Routes.intercity),
                  ),
                ],
              ),
            ),
            const MSectionHeader(label: 'Pesan lagi'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Column(
                children: [
                  if (user == null)
                    _SignInRow(
                      onTap: () async {
                        await context.pushNamed(Routes.signing);
                        ref.read(homeProvider.notifier).notifyUserHasChanged();
                      },
                    )
                  else
                    _RecapRow(
                      icon: Icons.restaurant_rounded,
                      title: 'Belum ada riwayat',
                      meta: 'Pesanan terakhirmu akan tampil di sini',
                      onTapPesan: () => context.pushNamed(Routes.orders),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = clock.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }
}

class _Header extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ANTAR KE',
                  style: BaseTypography.overline.copyWith(
                    fontSize: 11.sp,
                    color: BaseColor.inkLo,
                    letterSpacing: 0.4,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 14.sp,
                      color: BaseColor.brand,
                    ),
                    SizedBox(width: 4.w),
                    Flexible(
                      child: Text(
                        'Megamas, Manado',
                        overflow: TextOverflow.ellipsis,
                        style: BaseTypography.bodyStrong.copyWith(
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 16.sp,
                      color: BaseColor.inkLo,
                    ),
                  ],
                ),
              ],
            ),
          ),
          _NotificationBell(),
        ],
      ),
    );
  }
}

class _NotificationBell extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadAsync = ref.watch(unreadNotificationCountProvider);
    final unread = unreadAsync.value ?? 0;

    return GestureDetector(
      onTap: () => context.pushNamed(Routes.notifications),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: BaseColor.transparent,
          shape: BoxShape.circle,
          border: Border.all(color: BaseColor.border),
        ),
        alignment: Alignment.center,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 16.sp,
              color: BaseColor.inkHi,
            ),
            if (unread > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: BaseColor.brand,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecapRow extends StatelessWidget {
  const _RecapRow({
    required this.icon,
    required this.title,
    required this.meta,
    this.onTapPesan,
  });

  final IconData icon;
  final String title;
  final String meta;
  final VoidCallback? onTapPesan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Row(
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: BaseColor.surfaceAlt,
              borderRadius: BorderRadius.circular(10.r),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16.sp, color: BaseColor.inkHi),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: BaseTypography.bodyMedium.copyWith(fontSize: 13.sp),
                ),
                SizedBox(height: 2.h),
                Text(
                  meta,
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTapPesan,
            behavior: HitTestBehavior.opaque,
            child: Text(
              'Pesan',
              style: BaseTypography.bodyStrong.copyWith(
                color: BaseColor.brand,
                fontSize: 12.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignInRow extends StatelessWidget {
  const _SignInRow({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        children: [
          Icon(Icons.login_rounded, color: BaseColor.brand, size: 20.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Masuk untuk mulai pesan',
              style: BaseTypography.bodyMedium.copyWith(color: BaseColor.brand),
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            color: BaseColor.brand,
            size: 16.sp,
          ),
        ],
      ),
    );
  }
}
