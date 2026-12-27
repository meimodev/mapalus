import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_controller.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/order_decision_sheets.dart';

/// Merchant dashboard per `design/screens-partner.jsx` ScrMerchantDash.
/// Stats header + order-queue tabs (Baru/Diproses/Siap) with accept/reject.
/// Fully repo-backed: stats from [dashboardProvider], queue from [ordersProvider].
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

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
        data: (data) => _DashboardContent(data: data),
      ),
    );
  }
}

class _DashboardContent extends ConsumerStatefulWidget {
  const _DashboardContent({required this.data});

  final DashboardData data;

  @override
  ConsumerState<_DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends ConsumerState<_DashboardContent> {
  /// 0 = Baru (placed), 1 = Diproses (accepted, also with a kurir), 2 = Siap (delivered).
  int _tab = 0;

  bool _inTab(OrderStatus status, int tab) => switch (tab) {
    0 => status == OrderStatus.placed,
    1 => isInProgress(status),
    _ => status == OrderStatus.delivered,
  };

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final partner = data.partner;
    final ordersState = ref.watch(ordersProvider);
    final open =
        partner != null &&
        partner.isActive &&
        partner.openHour.isNotEmpty &&
        partner.closeHour.isNotEmpty;

    final orders = ordersState.allOrders;
    int countOf(int tab) => orders.where((o) => _inTab(o.status, tab)).length;
    final tabOrders = orders.where((o) => _inTab(o.status, _tab)).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h16,
          _Header(
            name: partner?.name ?? 'Partner Anda',
            open: open,
            onSettings: () async {
              await context.pushNamed('settings');
              ref.invalidate(dashboardProvider);
            },
          ),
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
          const BalanceCard(),
          Row(
            children: [
              _Tab(
                label: 'Baru',
                count: countOf(0),
                active: _tab == 0,
                onTap: () => setState(() => _tab = 0),
              ),
              Gap.w8,
              _Tab(
                label: 'Diproses',
                count: countOf(1),
                active: _tab == 1,
                onTap: () => setState(() => _tab = 1),
              ),
              Gap.w8,
              _Tab(
                label: 'Siap',
                count: countOf(2),
                active: _tab == 2,
                onTap: () => setState(() => _tab = 2),
              ),
            ],
          ),
          Gap.h16,
          if (ordersState.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: MLoading()),
            )
          else if (tabOrders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: MEmptyState(
                icon: Icons.receipt_long_outlined,
                title: ordersState.error == null
                    ? 'Belum ada pesanan'
                    : 'Gagal memuat pesanan',
                subtitle:
                    ordersState.error ?? 'Pesanan baru akan muncul di sini.',
              ),
            )
          else
            ...tabOrders.asMap().entries.map((e) {
              final isFirstNew = _tab == 0 && e.key == 0;
              return Padding(
                padding: EdgeInsets.only(bottom: BaseSize.h12),
                child: GestureDetector(
                  onTap: () => context.push('/order-detail', extra: e.value.id),
                  child: isFirstNew
                      ? _NewOrderAlert(
                          order: e.value,
                          onAccept: () => showAcceptSheet(context, e.value),
                          onReject: () => showRejectSheet(context, e.value),
                        )
                      : _OrderRow(
                          order: e.value,
                          showAccept: _tab == 0,
                          onAccept: () => showAcceptSheet(context, e.value),
                        ),
                ),
              );
            }),
          Gap.h24,
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.open,
    required this.onSettings,
  });

  final String name;
  final bool open;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
              Gap.h4,
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: open
                          ? context.colors.success
                          : context.colors.inkLo,
                    ),
                  ),
                  Gap.w8,
                  Expanded(
                    child: Text(
                      open ? 'Buka · menerima pesanan' : 'Tutup',
                      style: context.text.bodyStrong.copyWith(
                        color: context.colors.inkHi,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onSettings,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.surface,
              border: Border.all(color: context.colors.border),
            ),
            child: Icon(
              Icons.settings_outlined,
              size: 18,
              color: context.colors.inkHi,
            ),
          ),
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

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
          decoration: BoxDecoration(
            color: active ? context.colors.brand : context.colors.surface,
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            border: Border.all(
              color: active ? context.colors.brand : context.colors.border,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$label · $count',
                style: context.text.tab.w600.copyWith(
                  color: active ? context.colors.onBrand : context.colors.inkHi,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NewOrderAlert extends StatelessWidget {
  const _NewOrderAlert({
    required this.order,
    required this.onAccept,
    required this.onReject,
  });

  final OrderApp order;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: context.colors.brandSoft,
        borderRadius: BorderRadius.circular(BaseSize.radiusLg),
        border: Border.all(color: context.colors.brandInk, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const MBadge(label: 'Pesanan baru', tone: MBadgeTone.brand),
              Text(
                _timeAgo(order.createdAt),
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
            ],
          ),
          Gap.h12,
          Text(
            '${order.createdAt.EddMMMHHmm} · ${order.products.length} item',
            style: context.text.bodyStrong.copyWith(
              color: context.colors.inkHi,
            ),
          ),
          Gap.h4,
          Text(
            order.products
                .map(
                  (p) =>
                      '${p.quantity.toStringWithoutPointZeroTrail()}× ${p.product.name}',
                )
                .join(', '),
            style: context.text.small.copyWith(color: context.colors.ink),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.h12,
          Row(
            children: [
              Expanded(
                child: MButton(
                  label: 'Tolak',
                  variant: MButtonVariant.secondary,
                  size: MButtonSize.sm,
                  full: true,
                  onPressed: onReject,
                ),
              ),
              Gap.w8,
              Expanded(
                child: MButton(
                  label: 'Terima',
                  size: MButtonSize.sm,
                  full: true,
                  onPressed: onAccept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({
    required this.order,
    required this.showAccept,
    required this.onAccept,
  });

  final OrderApp order;
  final bool showAccept;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return MCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.createdAt.EddMMMHHmm,
                  style: context.text.bodyStrong.copyWith(
                    color: context.colors.inkHi,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Gap.h4,
                Text(
                  '${order.products.length} item · ${_timeAgo(order.createdAt)}',
                  style: context.text.small.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
              ],
            ),
          ),
          if (showAccept) ...[
            Gap.w8,
            MButton(label: 'Terima', size: MButtonSize.sm, onPressed: onAccept),
          ],
        ],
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

String _timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hr lalu';
}
