import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/order_decision_sheets.dart';
import 'package:mapalus_partner/app/modules/shop_hours/shop_hours_screen.dart';

import 'orders_controller.dart';
import 'orders_export_sheet.dart';

/// The shop's queue, one tab for each step. In "Baru" the shop answers; the rest is to cook from and
/// to look back on.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  int _tab = 0;

  /// The widths leave room for two digits.
  static const _tabs = [
    (label: 'Baru', width: 6, empty: 'Belum ada pesanan baru'),
    (label: 'Diproses', width: 7, empty: 'Tidak ada pesanan yang diproses'),
    (label: 'Sampai', width: 6, empty: 'Tidak ada pesanan yang baru sampai'),
    (label: 'Selesai', width: 5, empty: 'Belum ada yang selesai hari ini'),
  ];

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
    final inTab = all.where((o) => _matchesTab(o.status, _tab)).toList();
    // In "Baru" the customer who has waited longest comes first.
    final shown = _tab == 0 ? inTab.reversed.toList() : inTab;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            MediaQuery.of(context).padding.top + 16.h,
            20.w,
            16.h,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pesanan', style: context.text.displayMd),
                    Text(
                      DateFormat('EEEE, d MMMM', 'id').format(DateTime.now()),
                      style: context.text.body.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              MButton(
                label: 'Ekspor',
                variant: MButtonVariant.secondary,
                leading: Icon(Icons.picture_as_pdf_outlined, size: 18.sp),
                onPressed: () => showOrdersExportSheet(context),
              ),
            ],
          ),
        ),
        Container(
          margin: EdgeInsets.symmetric(horizontal: 20.w),
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: context.colors.border),
          ),
          child: Row(
            children: [
              for (final (i, tab) in _tabs.indexed)
                Expanded(
                  flex: tab.width,
                  child: _Segment(
                    label: tab.label,
                    // What is done needs no one.
                    count: i == 3
                        ? 0
                        : all.where((o) => _matchesTab(o.status, i)).length,
                    urgent: i == 0,
                    active: _tab == i,
                    onTap: () => setState(() => _tab = i),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: state.isLoading
              ? const Center(child: MLoading())
              : shown.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: MEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: state.error == null
                          ? _tabs[_tab].empty
                          : 'Gagal memuat pesanan',
                      subtitle:
                          state.error ??
                          (_tab == 0
                              ? 'Pesanan baru akan muncul di sini.'
                              : null),
                    ),
                  ),
                )
              : ListView.separated(
                  // Another tab starts at its top.
                  key: ValueKey(_tab),
                  padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => SizedBox(height: 12.h),
                  itemBuilder: (_, i) => _OrderCard(shown[i]),
                ),
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.count,
    required this.urgent,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;

  /// These wait for the shop: the count is a red badge, as on the bottom bar.
  final bool urgent;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 44.h,
        padding: EdgeInsets.symmetric(horizontal: 6.w),
        decoration: BoxDecoration(
          color: active ? context.colors.brandTile : null,
          borderRadius: BorderRadius.circular(12.r),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              Text(
                count > 0 && !urgent ? '$label $count' : label,
                style: context.text.body.w600.tabular.copyWith(
                  color: active ? context.colors.brand : context.colors.inkLo,
                ),
              ),
              if (count > 0 && urgent) ...[
                SizedBox(width: 6.w),
                Badge.count(count: count),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _OrderCard extends ConsumerWidget {
  const _OrderCard(this.order);

  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isNew = order.status == OrderStatus.placed;
    if (isNew) ref.watch(minuteProvider);
    // Until it is picked up, the kitchen works from this card.
    final toCook =
        isNew ||
        order.status == OrderStatus.accepted ||
        order.status == OrderStatus.claimed;
    final earned =
        order.status != OrderStatus.rejected &&
        (order.status != OrderStatus.canceled || order.pickedUpAt != null);
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);

    return MCard(
      onTap: () => context.push('/order-detail', extra: order.id),
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  order.orderBy.name,
                  style: context.text.h3,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (earned) ...[
                SizedBox(width: 12.w),
                Text(
                  'Rp ${NumberFormat('#,###', 'id').format(order.shopIncome.toInt())}',
                  style: context.text.h3.tabular,
                ),
              ],
            ],
          ),
          SizedBox(height: 2.h),
          Text(
            [
              '#${order.number}',
              if (isNew)
                'masuk ${timeAgo(order.createdAt)}'
              else if (isToday(order.createdAt))
                order.createdAt.HHmm
              else
                order.createdAt.EddMMMHHmm,
            ].join(' · '),
            style: quiet,
          ),
          SizedBox(height: 12.h),
          if (toCook) ...[
            for (final item in order.products.take(_maxItems)) _Item(item),
            if (order.products.length > _maxItems)
              Text(
                '+${order.products.length - _maxItems} produk lain',
                style: quiet,
              ),
            if (order.note.isNotEmpty)
              Container(
                margin: EdgeInsets.only(top: 8.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  order.note,
                  style: context.text.body,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (order.delivery case final delivery?) ...[
              SizedBox(height: 12.h),
              _IconLine(
                icon: Icons.schedule_rounded,
                text: delivery.deliveryTimeLabel,
                color: context.colors.inkLo,
              ),
            ],
          ] else
            Text(
              order.products
                  .map((item) => '${_quantity(item)} ${item.product.name}')
                  .join(', '),
              style: context.text.body,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (isNew) ...[
            SizedBox(height: 16.h),
            Row(
              children: [
                Expanded(
                  child: MButton(
                    label: 'Tolak',
                    variant: MButtonVariant.secondary,
                    full: true,
                    onPressed: () => showRejectSheet(context, order),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  flex: 2,
                  child: MButton(
                    label: 'Terima',
                    full: true,
                    onPressed: () => showAcceptSheet(context, order),
                  ),
                ),
              ],
            ),
          ] else ...[
            SizedBox(height: 8.h),
            _status(context),
          ],
        ],
      ),
    );
  }

  /// Where the order is now, or how it ended.
  Widget _status(BuildContext context) {
    final colors = context.colors;
    final courier = order.driverName.isEmpty ? 'Kurir' : order.driverName;
    final reason = order.cancelReason.isEmpty ? '' : ' · ${order.cancelReason}';
    final (icon, text, color) = switch (order.status) {
      OrderStatus.placed || OrderStatus.accepted => (
        Icons.hourglass_top_rounded,
        'Menunggu kurir',
        colors.warning,
      ),
      OrderStatus.claimed => (
        Icons.two_wheeler_rounded,
        '$courier menuju toko',
        colors.info,
      ),
      OrderStatus.inTransit => (
        Icons.two_wheeler_rounded,
        '$courier sedang mengantar',
        colors.info,
      ),
      OrderStatus.delivered => (
        Icons.where_to_vote_rounded,
        'Sudah sampai',
        colors.success,
      ),
      OrderStatus.finished => (
        Icons.check_circle_rounded,
        'Selesai',
        colors.success,
      ),
      OrderStatus.rejected => (
        Icons.cancel_rounded,
        'Ditolak$reason',
        colors.danger,
      ),
      OrderStatus.canceled => (
        Icons.cancel_rounded,
        'Dibatalkan$reason',
        colors.inkLo,
      ),
    };
    return _IconLine(icon: icon, text: text, color: color);
  }
}

const _maxItems = 4;

String _quantity(ProductOrder item) =>
    '${item.quantity.toStringWithoutPointZeroTrail()}×';

/// "2× Nasi Cakalang", with the names under each other.
class _Item extends StatelessWidget {
  const _Item(this.item);

  final ProductOrder item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 4.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: 32.w),
          child: Text(
            _quantity(item),
            style: context.text.bodyLg.w600.tabular.copyWith(
              color: context.colors.inkHi,
            ),
          ),
        ),
        SizedBox(width: 4.w),
        Expanded(child: Text(item.product.name, style: context.text.bodyLg)),
      ],
    ),
  );
}

class _IconLine extends StatelessWidget {
  const _IconLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 16.sp, color: color),
      SizedBox(width: 6.w),
      Expanded(
        child: Text(
          text,
          style: context.text.body.w500.copyWith(color: color),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}
