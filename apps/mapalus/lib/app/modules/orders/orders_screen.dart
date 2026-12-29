import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Pesanan list — bottom-tab anchor. Maps to `screens-flows.jsx` ScrOrders:
/// two segments, Aktif (placed/accepted/delivered) and Riwayat
/// (finished/canceled/rejected).
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersProvider);
    final all = state.orders;
    final active = all.where((o) => o.status.isActive).toList();
    final history = all.where((o) => !o.status.isActive).toList();
    final shown = _tab == 0 ? active : history;
    final more = _tab == 1 && state.more;

    return LoadingWrapper(
      loading: state.isLoading,
      child: Scaffold(
        backgroundColor: context.colors.canvas,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20.w,
                MediaQuery.of(context).padding.top + 12.h,
                20.w,
                12.h,
              ),
              child: Text('Pesanan', style: context.text.displayMd),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
              child: Row(
                children: [
                  _Segment(
                    label: 'Aktif',
                    count: active.length,
                    active: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  SizedBox(width: 8.w),
                  _Segment(
                    label: 'Riwayat',
                    active: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty && state.error != null
                  ? Center(
                      child: MEmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Gagal memuat',
                        subtitle: state.error,
                        actionLabel: 'Coba lagi',
                        onAction: () => ref.invalidate(ordersProvider),
                      ),
                    )
                  : shown.isEmpty
                  ? Center(
                      child: MEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: _tab == 0
                            ? 'Belum ada pesanan aktif'
                            : 'Belum ada riwayat',
                        subtitle:
                            'Yuk mulai pesan makanan dari warung di '
                            'sekitar kamu.',
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 100.h),
                      itemCount: shown.length + (more ? 1 : 0),
                      separatorBuilder: (_, _) => SizedBox(height: 12.h),
                      itemBuilder: (_, i) => i == shown.length
                          ? const MLoadMore(orderHistoryList)
                          : _OrderCard(
                              order: shown[i],
                              onTap: () => context.pushNamed(
                                Routes.orderDetail,
                                extra: shown[i],
                              ),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.active,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: active ? context.colors.surface : Colors.transparent,
            border: Border.all(
              color: active ? context.colors.border : Colors.transparent,
            ),
            borderRadius: BorderRadius.circular(12.r),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style:
                    (active ? context.text.body.w600 : context.text.body.w500)
                        .copyWith(
                          color: active
                              ? context.colors.inkHi
                              : context.colors.inkLo,
                        ),
              ),
              if (count != null && count! > 0) ...[
                SizedBox(width: 4.w),
                Text(
                  '·$count',
                  style: context.text.body.w600.copyWith(
                    color: context.colors.brandInk,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderApp order;
  final VoidCallback onTap;

  ({String label, MBadgeTone tone}) get _badge => switch (order.status) {
    OrderStatus.placed => (label: 'Menunggu', tone: MBadgeTone.warning),
    OrderStatus.accepted => (label: 'Sedang diproses', tone: MBadgeTone.info),
    OrderStatus.claimed => (label: 'Kurir ditugaskan', tone: MBadgeTone.info),
    OrderStatus.inTransit => (label: 'Diantar kurir', tone: MBadgeTone.brand),
    OrderStatus.delivered => (label: 'Telah diantar', tone: MBadgeTone.brand),
    OrderStatus.finished => (label: 'Selesai', tone: MBadgeTone.success),
    OrderStatus.rejected => (label: 'Ditolak', tone: MBadgeTone.danger),
    OrderStatus.canceled => (label: 'Dibatalkan', tone: MBadgeTone.neutral),
  };

  String get _itemsSummary {
    final count = order.products.length;
    if (count == 0) return '—';
    if (count == 1) return order.products.first.product.name;
    return '$count item';
  }

  @override
  Widget build(BuildContext context) {
    final badge = _badge;
    return MCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MBadge(label: badge.label, tone: badge.tone, dense: true),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  order.createdAt.EddMMMHHmm,
                  style: context.text.caption.copyWith(
                    color: context.colors.inkLo,
                  ),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            order.partnerName.isNotEmpty ? order.partnerName : order.partnerId,
            style: context.text.bodyStrong.copyWith(
              color: context.colors.inkHi,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            _itemsSummary,
            style: context.text.caption.copyWith(color: context.colors.inkLo),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.payment.amount.formatNumberToCurrency(),
                style: context.text.bodyStrong.tabular.copyWith(
                  color: context.colors.brandInk,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18.sp,
                color: context.colors.inkLo,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
