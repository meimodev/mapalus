import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ordersProvider);
    final notifier = ref.read(ordersProvider.notifier);

    final allOrders = state.tempOrders;
    final filteredOrders = state.orders;

    return LoadingWrapper(
      loading: state.isLoading,
      child: Scaffold(
        backgroundColor: BaseColor.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSize.w20,
                MediaQuery.of(context).padding.top + BaseSize.h24,
                BaseSize.w20,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Pesanan', style: BaseTypography.display.toAccent),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: BaseSize.w8,
                      vertical: BaseSize.h4,
                    ),
                    decoration: BoxDecoration(
                      color: BaseColor.accentPill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${allOrders.length} total',
                      style: BaseTypography.small.toAccent,
                    ),
                  ),
                ],
              ),
            ),
            Gap.h4,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
              child: Text(
                _todayLabel(),
                style: BaseTypography.small.toMuted,
              ),
            ),
            Gap.h12,
            _FilterChips(
              activeFilter: state.activeFilter,
              onFilterChanged: notifier.onChangeFilterActiveIndex,
            ),
            Gap.h12,
            Expanded(
              child: filteredOrders.isEmpty
                  ? _EmptyOrders()
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        BaseSize.w20,
                        0,
                        BaseSize.w20,
                        92,
                      ),
                      itemCount: filteredOrders.length,
                      separatorBuilder: (_, _) => Gap.h12,
                      itemBuilder: (_, index) => _OrderCard(
                        order: filteredOrders[index],
                        onTap: () => context.pushNamed(Routes.orderDetail),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    return now.EEEEddMMMyyyy;
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.activeFilter, required this.onFilterChanged});

  final OrderStatus? activeFilter;
  final void Function(OrderStatus?) onFilterChanged;

  static const _filters = <(String, OrderStatus?)>[
    ('Semua', null),
    ('Menunggu', OrderStatus.placed),
    ('Diproses', OrderStatus.accepted),
    ('Diantar', OrderStatus.delivered),
    ('Selesai', OrderStatus.finished),
    ('Dibatalkan', OrderStatus.canceled),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => Gap.w8,
        itemBuilder: (_, index) {
          final (label, status) = _filters[index];
          final active = activeFilter == status;
          return GestureDetector(
            onTap: () => onFilterChanged(status),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: BaseSize.w12,
                vertical: BaseSize.h4,
              ),
              decoration: BoxDecoration(
                color: active ? BaseColor.accent : BaseColor.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? BaseColor.accent : BaseColor.border,
                ),
              ),
              child: Text(
                label,
                style: BaseTypography.small.copyWith(
                  color: active ? BaseColor.background : BaseColor.muted,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final OrderApp order;
  final VoidCallback onTap;

  Color get _statusColor => switch (order.status) {
        OrderStatus.placed => BaseColor.accent,
        OrderStatus.accepted => BaseColor.success,
        OrderStatus.rejected => BaseColor.danger,
        OrderStatus.delivered => BaseColor.accent,
        OrderStatus.finished => BaseColor.muted,
        OrderStatus.canceled => BaseColor.danger,
      };

  String get _statusLabel => switch (order.status) {
        OrderStatus.placed => 'Menunggu',
        OrderStatus.accepted => 'Diproses',
        OrderStatus.rejected => 'Ditolak',
        OrderStatus.delivered => 'Diantar',
        OrderStatus.finished => 'Selesai',
        OrderStatus.canceled => 'Dibatalkan',
      };

  String get _productsSummary =>
      order.products.map((p) => p.product.name).join(', ');

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(BaseSize.w12),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(order.id, style: BaseTypography.mono.toMuted),
                Gap.w8,
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: BaseSize.w8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel,
                    style: BaseTypography.tab.copyWith(color: _statusColor),
                  ),
                ),
                const Spacer(),
                Text(
                  order.createdAt.EddMMMHHmm,
                  style: BaseTypography.small.toMuted,
                ),
              ],
            ),
            Gap.h8,
            Text(order.partnerId, style: BaseTypography.bodyMedium.bold),
            Gap.h4,
            Text(
              _productsSummary,
              style: BaseTypography.small.toMuted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Gap.h8,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  order.payment.amount.formatNumberToCurrency(),
                  style: BaseTypography.body.toAccent.bold,
                ),
                Row(
                  children: [
                    Text(
                      '${order.products.length} produk',
                      style: BaseTypography.small.toMuted,
                    ),
                    Gap.w4,
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: BaseColor.muted,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 72),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: BaseColor.muted,
            ),
            Gap.h12,
            Text(
              'Belum ada pesanan',
              style: BaseTypography.heading.toMuted,
            ),
            Gap.h4,
            Text(
              'Pesanan Anda akan muncul di sini',
              style: BaseTypography.small,
            ),
          ],
        ),
      ),
    );
  }
}
