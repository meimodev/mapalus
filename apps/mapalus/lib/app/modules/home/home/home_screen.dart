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
/// - Header: notification bell.
/// - Editorial greeting (Fraunces 300, brand-coloured first name).
/// - Three service cards: Makanan, Belanja, Laundry. Antar Kota is hidden until it is real.
/// - The last order, once there is one.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    // Newest first.
    final lastOrder = user == null
        ? null
        : ref.watch(ordersProvider).orders.firstOrNull;
    final greeting = _greeting();
    final firstName = (user?.name ?? 'Kawan').split(' ').first;

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: 120.h),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 0),
                child: _NotificationBell(),
              ),
            ),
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
                ],
              ),
            ),
            if (user == null)
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 0),
                child: _SignInRow(
                  onTap: () => context.pushNamed(Routes.signing),
                ),
              )
            else if (lastOrder != null) ...[
              const MSectionHeader(label: 'Pesanan terakhir'),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: _LastOrderRow(order: lastOrder),
              ),
            ],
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

class _LastOrderRow extends StatelessWidget {
  const _LastOrderRow({required this.order});

  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.pushNamed(Routes.orderDetail, extra: order),
      child: Padding(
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
              child: Icon(
                Icons.receipt_long_outlined,
                size: 16.sp,
                color: BaseColor.inkHi,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
                    style: BaseTypography.bodyMedium.copyWith(fontSize: 13.sp),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${order.createdAt.EddMMMHHmm} · '
                    '${order.totalAmount.formatNumberToCurrency()}',
                    style: BaseTypography.caption.copyWith(
                      color: BaseColor.inkLo,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Lihat',
              style: BaseTypography.bodyStrong.copyWith(
                color: BaseColor.brand,
                fontSize: 12.sp,
              ),
            ),
          ],
        ),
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
