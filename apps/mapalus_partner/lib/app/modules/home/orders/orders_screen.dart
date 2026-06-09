import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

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
    1 => s == OrderStatus.accepted,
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
          child: Text('Pesanan', style: BaseTypography.displayMd),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
          child: Text(
            dateFmt.format(DateTime.now()),
            style: BaseTypography.caption.copyWith(color: BaseColor.inkLo),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final count = all.where((o) => _matchesTab(o.status, i)).length;
              return Padding(
                padding: EdgeInsets.only(
                  right: i == _tabs.length - 1 ? 0 : 6.w,
                ),
                child: _Segment(
                  label: _tabs[i],
                  count: i == 3 ? null : count,
                  active: _tab == i,
                  onTap: () => setState(() => _tab = i),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: state.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: BaseColor.brand),
                )
              : shown.isEmpty
              ? Center(
                  child: MEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada pesanan',
                    subtitle: _tab == 0
                        ? 'Pesanan baru akan muncul di sini.'
                        : 'Tidak ada pesanan di tab ini.',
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
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: active ? BaseColor.surface : BaseColor.transparent,
            border: Border.all(
              color: active ? BaseColor.border : BaseColor.transparent,
            ),
            borderRadius: BorderRadius.circular(12.r),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BaseTypography.caption.copyWith(
                    color: active ? BaseColor.inkHi : BaseColor.inkLo,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (count != null && count! > 0) ...[
                SizedBox(width: 3.w),
                Text(
                  '·$count',
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.brand,
                    fontWeight: FontWeight.w700,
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
    OrderStatus.delivered => (label: 'Diantar', tone: MBadgeTone.brand),
    OrderStatus.finished => (label: 'Selesai', tone: MBadgeTone.success),
    OrderStatus.rejected => (label: 'Ditolak', tone: MBadgeTone.danger),
    OrderStatus.canceled => (label: 'Dibatalkan', tone: MBadgeTone.neutral),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeFmt = DateFormat('HH:mm');
    final numFmt = NumberFormat('#,###', 'id');
    final items = order.products.map((p) => p.product.name).join(', ');
    final badge = _badge;
    final shortId = order.id.length > 8 ? order.id.substring(0, 8) : order.id;

    return MCard(
      onTap: () => context.push('/order-detail', extra: order.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#$shortId',
                style: BaseTypography.mono.copyWith(color: BaseColor.inkLo),
              ),
              SizedBox(width: 8.w),
              MBadge(label: badge.label, tone: badge.tone, dense: true),
              const Spacer(),
              Text(
                timeFmt.format(order.createdAt),
                style: BaseTypography.caption.copyWith(color: BaseColor.inkLo),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            order.orderBy.name,
            style: BaseTypography.bodyStrong.copyWith(color: BaseColor.inkHi),
          ),
          SizedBox(height: 2.h),
          Text(
            items,
            style: BaseTypography.caption.copyWith(color: BaseColor.inkLo),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Rp ${numFmt.format(order.totalAmount.toInt())}',
                style: BaseTypography.bodyStrong.copyWith(
                  color: BaseColor.brand,
                ),
              ),
              if (order.status == OrderStatus.placed)
                Row(
                  children: [
                    MButton(
                      label: 'Tolak',
                      size: MButtonSize.sm,
                      variant: MButtonVariant.secondary,
                      onPressed: () => _showRejectSheet(context, ref),
                    ),
                    SizedBox(width: 8.w),
                    MButton(
                      label: 'Terima',
                      size: MButtonSize.sm,
                      onPressed: () =>
                          ref.read(ordersProvider.notifier).acceptOrder(order),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRejectSheet(BuildContext context, WidgetRef ref) {
    showMSheet(
      context: context,
      builder: (_) => _RejectSheet(order: order),
    );
  }
}

class _RejectSheet extends ConsumerStatefulWidget {
  const _RejectSheet({required this.order});
  final OrderApp order;

  @override
  ConsumerState<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends ConsumerState<_RejectSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MSheetHeader(
            title: 'Tolak pesanan',
            subtitle: 'Beri tahu pelanggan alasan penolakan.',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MField(
                  placeholder: 'Alasan penolakan…',
                  controller: _ctrl,
                  multiline: true,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: 16.h),
                MButton(
                  label: 'Tolak pesanan',
                  variant: MButtonVariant.destructive,
                  full: true,
                  onPressed: _ctrl.text.trim().isEmpty
                      ? null
                      : () {
                          ref
                              .read(ordersProvider.notifier)
                              .rejectOrder(widget.order, _ctrl.text.trim());
                          Navigator.of(context).pop();
                        },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
