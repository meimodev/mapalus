import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_controller.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/app/modules/shop_hours/shop_hours_screen.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Merchant dashboard per `design/screens-partner.jsx` ScrMerchantDash.
/// How many orders wait for an answer and today's numbers. The orders are on the Pesanan tab, the
/// shop's hours behind the clock at the top.
/// Fully repo-backed: stats from [dashboardProvider], queue from [ordersProvider].
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, this.onOpenOrders});

  /// Goes to the Pesanan tab.
  final VoidCallback? onOpenOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDashboard = ref.watch(dashboardProvider);

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
      child: asyncDashboard.when(
        loading: () => const _DashboardShimmer(),
        error: (error, _) => _DashboardError(
          message: AppException.messageOf(error),
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (data) =>
            _DashboardContent(data: data, onOpenOrders: onOpenOrders),
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({required this.data, required this.onOpenOrders});

  final DashboardData data;
  final VoidCallback? onOpenOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partner = data.partner;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h16,
          _Header(
            shop: partner,
            onSettings: () async {
              await context.pushNamed('settings');
              ref.invalidate(dashboardProvider);
            },
          ),
          Gap.h16,
          const AlarmPermissionCard(),
          _NewOrders(onOpen: onOpenOrders),
          Gap.h16,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 10,
                  child: _StatCard(
                    label: 'Pesanan\nhari ini',
                    value: data.totalOrders.toString(),
                  ),
                ),
                Gap.w8,
                Expanded(
                  // The longest value.
                  flex: 13,
                  child: _StatCard(
                    label: 'Pendapatan',
                    value: data.revenue.formatNumberToCurrency(),
                  ),
                ),
                Gap.w8,
                Expanded(
                  flex: 8,
                  child: _StatCard(
                    label: 'Rating',
                    value: (partner?.rating ?? 0) > 0
                        ? partner!.rating.toStringAsFixed(1)
                        : '-',
                  ),
                ),
              ],
            ),
          ),
          Gap.h16,
          const TopUpNotice(),
          const WithdrawalNotice(),
          const BalanceCard(),
          Gap.h24,
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.shop, required this.onSettings});

  final Partner? shop;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(minuteProvider);
    final now = DateTime.now();
    final open = shop?.isOpenAt(now) ?? false;
    final sign = shop == null ? null : doorSign(shop!, now);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shop?.name ?? 'Partner Anda', style: context.text.h3),
              if (sign?.change case final change?)
                Text(
                  change,
                  style: context.text.small.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
            ],
          ),
        ),
        if (sign != null) ...[
          Gap.w12,
          HeaderIconButton(
            icon: open ? Icons.schedule_rounded : Icons.lock_clock_outlined,
            label: 'Jam operasional',
            text: sign.status,
            active: open,
            onTap: () => context.pushNamed('shop-hours'),
          ),
        ],
        Gap.w8,
        HeaderIconButton(
          icon: Icons.settings_outlined,
          label: 'Pengaturan',
          onTap: onSettings,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MCard(
      padding: EdgeInsets.all(BaseSize.w12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Smaller rather than cut off: these are the shop's numbers.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label.toUpperCase(),
              softWrap: false,
              style: context.text.overline.copyWith(
                color: context.colors.inkLo,
              ),
            ),
          ),
          Gap.h4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              softWrap: false,
              style: context.text.displayMd.tabular.copyWith(
                fontSize: 16.sp,
                height: 20 / 14,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One card for all orders that wait for an answer: answering them is for the Pesanan tab.
class _NewOrders extends ConsumerWidget {
  const _NewOrders({required this.onOpen});

  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(minuteProvider);
    final state = ref.watch(ordersProvider);
    final waiting = state.allOrders.where(isNew).toList();

    if (waiting.isEmpty) {
      return Semantics(
        button: true,
        child: MCard(
          onTap: onOpen,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  state.error ??
                      (state.isLoading
                          ? 'Memuat pesanan…'
                          : 'Belum ada pesanan baru'),
                  style: context.text.body.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.colors.inkLo),
            ],
          ),
        ),
      );
    }

    // Newest first.
    final oldest = timeAgo(waiting.last.createdAt);
    return MCard(
      onTap: onOpen,
      background: context.colors.brandTile,
      borderColor: context.colors.brand,
      padding: EdgeInsets.all(BaseSize.w20),
      child: OnBrandTile(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${waiting.length} pesanan baru',
              style: context.text.displayMd.copyWith(
                color: context.colors.brand,
              ),
            ),
            Gap.h4,
            Text(
              waiting.length == 1 ? 'Masuk $oldest' : 'Terlama masuk $oldest',
              style: context.text.body,
            ),
            Gap.h16,
            MButton(label: 'Lihat pesanan', full: true, onPressed: onOpen),
          ],
        ),
      ),
    );
  }
}

class _DashboardShimmer extends StatelessWidget {
  const _DashboardShimmer();

  @override
  Widget build(BuildContext context) {
    Widget box(double h, {double? w}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: context.colors.border,
        borderRadius: BorderRadius.circular(BaseSize.radiusSm),
      ),
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          box(BaseSize.h24, w: BaseSize.w96),
          Gap.h16,
          Row(
            children: [
              Expanded(child: box(BaseSize.h48)),
              Gap.w8,
              Expanded(child: box(BaseSize.h48)),
              Gap.w8,
              Expanded(child: box(BaseSize.h48)),
            ],
          ),
          Gap.h16,
          box(BaseSize.h48),
          Gap.h16,
          box(BaseSize.h80),
          Gap.h12,
          box(BaseSize.h64),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: context.colors.danger,
            size: 48,
          ),
          Gap.h16,
          Text(
            message,
            style: context.text.bodyMedium,
            textAlign: TextAlign.center,
          ),
          Gap.h16,
          MButton(label: 'Coba Lagi', onPressed: onRetry),
        ],
      ),
    );
  }
}
