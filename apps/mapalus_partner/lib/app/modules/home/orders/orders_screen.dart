import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/order_decision_sheets.dart';

import 'orders_controller.dart';

/// Partner order queue — DS-widget rebuild (Iter 8). Adds a Baru/Diproses/Siap/
/// Selesai segmented control (in-widget filtering, controller untouched), MCard
/// rows, MBadge status, MButton quick actions, MBottomSheet reject flow.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  int _tab = 0;

  static const _tabs = ['Baru', 'Diproses', 'Siap', 'Selesai'];

  bool _matchesTab(OrderStatus s, int tab) => switch (tab) {
    0 => s == OrderStatus.placed,
    1 => isInProgress(s),
    2 => s == OrderStatus.delivered,
    _ =>
      s == OrderStatus.finished ||
          s == OrderStatus.canceled ||
          s == OrderStatus.rejected,
  };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersProvider);
    final all = state.allOrders;
    final shown = all.where((o) => _matchesTab(o.status, _tab)).toList();
    final dateFmt = DateFormat('EEEE, dd MMMM yyyy', 'id');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            MediaQuery.of(context).padding.top + 16.h,
            20.w,
            2.h,
          ),
          child: Text('Pesanan', style: context.text.displayMd),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
          child: Text(
            dateFmt.format(DateTime.now()),
            style: context.text.caption.copyWith(color: context.colors.inkLo),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final count = all.where((o) => _matchesTab(o.status, i)).length;
              return Expanded(
                flex: i == 1 ? 4 : 3, // "Diproses" is the longest
                child: Padding(
                  padding: EdgeInsets.only(
                    right: i == _tabs.length - 1 ? 0 : 6.w,
                  ),
                  child: _Segment(
                    label: _tabs[i],
                    count: i == 3 ? null : count,
                    active: _tab == i,
                    onTap: () => setState(() => _tab = i),
                  ),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: state.isLoading
              ? const Center(child: MLoading())
              : shown.isEmpty
              ? Center(
                  child: MEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: state.error == null
                        ? 'Belum ada pesanan'
                        : 'Gagal memuat pesanan',
                    subtitle:
                        state.error ??
                        (_tab == 0
                            ? 'Pesanan baru akan muncul di sini.'
                            : 'Tidak ada pesanan di tab ini.'),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => SizedBox(height: 12.h),
                  itemBuilder: (_, i) => _OrderCard(order: shown[i]),
                ),
        ),
      ],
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
    return GestureDetector(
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Text(
                label,
                style:
                    (active ? context.text.caption.w600 : context.text.caption)
                        .copyWith(
                          color: active
                              ? context.colors.inkHi
                              : context.colors.inkLo,
                        ),
              ),
              if (count != null && count! > 0) ...[
                SizedBox(width: 3.w),
                Text(
                  '·$count',
                  style: context.text.caption.w600.copyWith(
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

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order});
  final OrderApp order;

  ({String label, MBadgeTone tone}) get _badge => switch (order.status) {
    OrderStatus.placed => (label: 'Menunggu', tone: MBadgeTone.warning),
    OrderStatus.accepted => (label: 'Diproses', tone: MBadgeTone.info),
    OrderStatus.claimed => (label: 'Kurir ditugaskan', tone: MBadgeTone.info),
    OrderStatus.inTransit => (label: 'Diantar kurir', tone: MBadgeTone.brand),
    OrderStatus.delivered => (label: 'Diantar', tone: MBadgeTone.brand),
    OrderStatus.finished => (label: 'Selesai', tone: MBadgeTone.success),
    OrderStatus.rejected => (label: 'Ditolak', tone: MBadgeTone.danger),
    OrderStatus.canceled => (label: 'Dibatalkan', tone: MBadgeTone.neutral),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final numFmt = NumberFormat('#,###', 'id');
    final items = order.products.map((p) => p.product.name).join(', ');
    final badge = _badge;

    return MCard(
      onTap: () => context.push('/order-detail', extra: order.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MBadge(label: badge.label, tone: badge.tone, dense: true),
              const Spacer(),
              Text(
                order.createdAt.EddMMMHHmm,
                style: context.text.caption.copyWith(
                  color: context.colors.inkLo,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            order.orderBy.name,
            style: context.text.bodyStrong.copyWith(
              color: context.colors.inkHi,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            items,
            style: context.text.caption.copyWith(color: context.colors.inkLo),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rp ${numFmt.format(order.shopIncome.toInt())}',
                style: context.text.bodyStrong.tabular.copyWith(
                  color: context.colors.brandInk,
                ),
              ),
              if (order.status == OrderStatus.placed)
                Row(
                  children: [
                    MButton(
                      label: 'Tolak',
                      size: MButtonSize.sm,
                      variant: MButtonVariant.secondary,
                      onPressed: () => showRejectSheet(context, order),
                    ),
                    SizedBox(width: 8.w),
                    MButton(
                      label: 'Terima',
                      size: MButtonSize.sm,
                      onPressed: () => showAcceptSheet(context, order),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
