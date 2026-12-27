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
/// - Large greeting, brand-coloured first name.
/// - Four service cards: Makanan opens the ordering flow, the others a [ComingSoonScreen].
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
      backgroundColor: context.colors.canvas,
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
            SizedBox(height: 8.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: RichText(
                text: TextSpan(
                  style: context.text.displayLg.copyWith(
                    fontSize: 32.sp,
                    height: 36 / 32,
                  ),
                  children: [
                    TextSpan(text: '$greeting,\n'),
                    TextSpan(
                      text: '$firstName.',
                      style: TextStyle(color: context.colors.brandInk),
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
                style: context.text.body.copyWith(color: context.colors.inkLo),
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
                  for (final service in ComingSoonService.values) ...[
                    SizedBox(height: 10.h),
                    MServiceCard(
                      icon: service.icon,
                      label: service.label,
                      subtitle: service.subtitle,
                      onTap: () => context.pushNamed(service.name),
                    ),
                  ],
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
          color: Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(color: context.colors.border),
        ),
        alignment: Alignment.center,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 16.sp,
              color: context.colors.inkHi,
            ),
            if (unread > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: BoxDecoration(
                    color: context.colors.brandInk,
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
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(10.r),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.receipt_long_outlined,
                size: 16.sp,
                color: context.colors.inkHi,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
                    style: context.text.bodyMedium.copyWith(fontSize: 13.sp),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${order.createdAt.EddMMMHHmm} · '
                    '${order.totalAmount.formatNumberToCurrency()}',
                    style: context.text.caption.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'Lihat',
              style: context.text.bodyStrong.copyWith(
                color: context.colors.brandInk,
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
          Icon(
            Icons.login_rounded,
            color: context.colors.brandInk,
            size: 20.sp,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Masuk untuk mulai pesan',
              style: context.text.bodyMedium.copyWith(
                color: context.colors.brandInk,
              ),
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            color: context.colors.brandInk,
            size: 16.sp,
          ),
        ],
      ),
    );
  }
}
