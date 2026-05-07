import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'orders_controller.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersState = ref.watch(ordersProvider);
    final now = DateTime.now();
    final dateFmt = DateFormat('EEEE, dd MMMM yyyy', 'id');

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Row(
            children: [
              Expanded(
                child: Text('Orders', style: BaseTypography.display.toAccent),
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
                  '${ordersState.allOrders.length} hari ini',
                  style: BaseTypography.small.toAccent,
                ),
              ),
            ],
          ),
          Gap.h4,
          Text(dateFmt.format(now), style: BaseTypography.small.toMuted),
          Gap.h16,
          Expanded(
            child: ordersState.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: BaseColor.accent),
                  )
                : ordersState.filteredOrders.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_rounded,
                          size: 48,
                          color: BaseColor.muted,
                        ),
                        Gap.h12,
                        Text(
                          'Belum ada pesanan hari ini',
                          style: BaseTypography.body.toMuted,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: ordersState.filteredOrders.length,
                    separatorBuilder: (_, _) => Gap.h12,
                    itemBuilder: (_, index) =>
                        _OrderCard(order: ordersState.filteredOrders[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Order Card ──────────────────────────────────────────────────────────────

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order});
  final OrderApp order;

  Color get _statusColor => switch (order.status) {
    OrderStatus.placed => BaseColor.accent,
    OrderStatus.accepted => const Color(0xFF3B82F6),
    OrderStatus.delivered => BaseColor.success,
    OrderStatus.finished => BaseColor.muted,
    OrderStatus.rejected => BaseColor.danger,
    OrderStatus.canceled => BaseColor.danger,
  };

  String get _statusLabel => switch (order.status) {
    OrderStatus.placed => 'Menunggu',
    OrderStatus.accepted => 'Diproses',
    OrderStatus.delivered => 'Diantar',
    OrderStatus.finished => 'Selesai',
    OrderStatus.rejected => 'Ditolak',
    OrderStatus.canceled => 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeFmt = DateFormat('HH:mm');
    final numFmt = NumberFormat('#,###', 'id');
    final items = order.products.map((p) => p.product.name).join(', ');

    return GestureDetector(
      onTap: () => context.push('/order-detail', extra: order.id),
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
                Text(
                  '#${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                  style: BaseTypography.mono.toMuted,
                ),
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
                  timeFmt.format(order.createdAt),
                  style: BaseTypography.small.toMuted,
                ),
              ],
            ),
            Gap.h8,
            Text(order.orderBy.name, style: BaseTypography.bodyMedium.bold),
            Gap.h4,
            Text(
              items,
              style: BaseTypography.small.toMuted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Gap.h8,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rp ${numFmt.format(order.totalAmount.toInt())}',
                  style: BaseTypography.body.toAccent.bold,
                ),
                if (order.status == OrderStatus.placed)
                  Row(
                    children: [
                      _QuickAction(
                        label: 'Tolak',
                        color: BaseColor.danger,
                        onPressed: () => _showRejectDialog(context, ref),
                      ),
                      Gap.w8,
                      _QuickAction(
                        label: 'Terima',
                        color: BaseColor.success,
                        onPressed: () => ref
                            .read(ordersProvider.notifier)
                            .acceptOrder(order),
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

  void _showRejectDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BaseColor.surface,
        title: Text('Tolak Pesanan', style: BaseTypography.heading),
        content: TextField(
          controller: controller,
          style: BaseTypography.body,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Alasan penolakan...',
            hintStyle: BaseTypography.body.toMuted,
            filled: true,
            fillColor: BaseColor.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Batal', style: BaseTypography.body.toMuted),
          ),
          TextButton(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.isEmpty) return;
              ref.read(ordersProvider.notifier).rejectOrder(order, reason);
              Navigator.of(ctx).pop();
            },
            child: Text(
              'Tolak',
              style: BaseTypography.body.copyWith(color: BaseColor.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.color,
    required this.onPressed,
  });
  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
          vertical: BaseSize.h4,
        ),
        decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Text(label, style: BaseTypography.small.copyWith(color: color)),
      ),
    );
  }
}
