import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import 'balances_screen.dart' show CloseUnpaidDialog;
import 'partners_screen.dart' show partnersProvider;

/// Pemantauan order — an operator reads who to call, and the shop or courier acts in their own app
/// (CONTEXT.md "Admin is not an order actor"). The one step here closes an order nobody paid for.
final monthOrdersProvider = StreamProvider.autoDispose<List<OrderApp>>((ref) {
  final now = DateTime.now();
  return ref
      .watch(orderRepoProvider)
      .readOrdersStream(
        GetOrdersRequest(
          dateRange: DateTimeRange(
            start: now.subtract(const Duration(days: 30)),
            // Open-ended, for a console that stays open for days.
            end: now.add(const Duration(days: 365)),
          ),
        ),
      );
});

const _filters = <(String, Set<OrderStatus>)>[
  ('Semua', {...OrderStatus.values}),
  ('Menunggu', {OrderStatus.placed}),
  (
    'Diproses',
    {OrderStatus.accepted, OrderStatus.claimed, OrderStatus.inTransit},
  ),
  ('Diantar', {OrderStatus.delivered}),
  ('Selesai', {OrderStatus.finished}),
  ('Batal', {OrderStatus.rejected, OrderStatus.canceled}),
];

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  int _filter = 0;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminSegmented(
            selected: _filter,
            onChanged: (i) => setState(() => _filter = i),
            segments: [for (final (label, _) in _filters) AdminSegment(label)],
          ),
          const SizedBox(height: AdminSpace.x5),
          Expanded(
            child: ref
                .watch(monthOrdersProvider)
                .when(
                  skipError: true, // keep what we have while it retries
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => AdminEmptyState(
                    icon: Icons.error_outline,
                    title: 'Gagal memuat order',
                    subtitle: AppException.messageOf(e),
                  ),
                  data: _content,
                ),
          ),
        ],
      ),
    );
  }

  Widget _content(List<OrderApp> all) {
    final statuses = _filters[_filter].$2;
    final orders = all.where((o) => statuses.contains(o.status)).toList();
    if (orders.isEmpty) {
      return const AdminEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Tidak ada order',
        subtitle: 'Belum ada order dengan status ini dalam 30 hari terakhir.',
      );
    }
    final selected = orders.firstWhere(
      (o) => o.id == _selectedId,
      orElse: () => orders.first,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 360,
          child: _OrderList(
            orders: orders,
            selectedId: selected.id,
            onSelect: (o) => setState(() => _selectedId = o.id),
          ),
        ),
        const SizedBox(width: AdminSpace.x5),
        Expanded(child: _OrderDetail(order: selected)),
      ],
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    required this.orders,
    required this.selectedId,
    required this.onSelect,
  });

  final List<OrderApp> orders;
  final String selectedId;
  final ValueChanged<OrderApp> onSelect;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(AdminSpace.x2),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: orders.length,
        itemBuilder: (_, i) {
          final o = orders[i];
          return Material(
            color: o.id == selectedId
                ? context.colors.brandTile
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AdminRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AdminRadius.md),
              onTap: () => onSelect(o),
              child: Padding(
                padding: const EdgeInsets.all(AdminSpace.x3),
                child: OnBrandTile(
                  active: o.id == selectedId,
                  builder: (context) => Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _shopName(o),
                              style: context.adminText.bodyStrong,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '#${o.number} · ${o.orderBy.name} · ${_time(o.createdAt)}',
                              style: context.adminText.small,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AdminSpace.x2),
                      _StatusBadge(status: o.status),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OrderDetail extends ConsumerWidget {
  const _OrderDetail({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopPhone = ref
        .watch(partnersProvider)
        .value
        ?.where((p) => p.id == order.partnerId)
        .firstOrNull
        ?.phone;
    final delivery = order.delivery;
    final destination = delivery?.destination;

    return AdminCard(
      child: SelectionArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(_shopName(order), style: context.adminText.h1),
                  ),
                  _StatusBadge(status: order.status),
                ],
              ),
              const SizedBox(height: AdminSpace.x4),
              AdminField(label: 'Nomor order', value: '#${order.number}'),
              AdminField(label: 'Telp mitra', value: shopPhone ?? ''),
              AdminField(
                label: 'Kurir',
                value: order.driverName.isNotEmpty
                    ? order.driverName
                    : order.confirmedAt == null
                    ? ''
                    : 'Belum ada kurir',
              ),
              AdminField(label: 'Telp kurir', value: order.driverPhone),
              AdminField(label: 'Konsumen', value: order.orderBy.name),
              AdminField(
                label: 'Tujuan',
                value: [
                  destination?.place ?? '',
                  destination?.detail ?? '',
                ].where((s) => s.isNotEmpty).join(' · '),
              ),
              AdminField(
                label: 'Waktu antar',
                // The date itself: deliveryTimeLabel says "Hari ini" for any past day.
                value: delivery == null
                    ? ''
                    : delivery.selectedTime.isNow
                    ? 'Antar sekarang'
                    : '${delivery.selectedDate.slashDate} · '
                          '${delivery.selectedTime.name.translate} · '
                          '${delivery.selectedTime.window}',
              ),
              Divider(height: AdminSpace.x6, color: context.colors.border),
              for (final item in order.products)
                AdminField(
                  label: '${item.quantity.toStringWithoutPointZeroTrail()}x',
                  value:
                      '${item.product.name} · '
                      '${item.totalPrice.formatNumberToCurrency()}',
                ),
              AdminField(label: 'Catatan', value: order.note),
              AdminField(
                label: 'Ongkos kirim',
                value: order.deliveryFee.formatNumberToCurrency(
                  canBeFree: true,
                ),
              ),
              if (order.serviceFee > 0)
                AdminField(
                  label: 'Biaya layanan',
                  value: order.serviceFee.formatNumberToCurrency(),
                ),
              if (order.discount > 0)
                AdminField(
                  label: 'Diskon voucher',
                  value: (-order.discount).formatBalance(),
                ),
              if (order.commission > 0)
                AdminField(
                  label: 'Komisi toko',
                  value: order.commission.formatNumberToCurrency(),
                ),
              AdminField(
                label: 'Total',
                value:
                    '${order.totalAmount.formatNumberToCurrency()} · '
                    '${switch (order.payment.method) {
                      PaymentMethod.cash => 'Tunai atau transfer',
                      PaymentMethod.transfer => 'Transfer',
                    }}',
              ),
              Divider(height: AdminSpace.x6, color: context.colors.border),
              for (final (label, time) in [
                ('Dibuat', order.createdAt),
                ('Dikonfirmasi', order.confirmedAt),
                ('Kurir ditugaskan', order.claimedAt),
                ('Diambil kurir', order.pickedUpAt),
                ('Diantar', order.deliveredAt),
                ('Selesai', order.finishedAt),
              ])
                if (time != null) AdminField(label: label, value: _time(time)),
              if (order.cancelReason.isNotEmpty)
                AdminField(label: 'Alasan batal', value: order.cancelReason),
              if (order.driverId.isNotEmpty &&
                  (order.status == OrderStatus.inTransit ||
                      order.status == OrderStatus.delivered))
                AdminButton(
                  label: 'Pelanggan tidak membayar',
                  variant: AdminButtonVariant.danger,
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => CloseUnpaidDialog(order: order),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, color, soft) = switch (status) {
      OrderStatus.placed => (
        Icons.schedule,
        context.colors.warning,
        context.colors.warningSoft,
      ),
      OrderStatus.rejected || OrderStatus.canceled => (
        Icons.cancel_outlined,
        context.colors.danger,
        context.colors.dangerSoft,
      ),
      OrderStatus.finished => (
        Icons.check_circle_outline,
        context.colors.success,
        context.colors.successSoft,
      ),
      _ => (
        Icons.local_shipping_outlined,
        context.colors.brand,
        context.colors.brandTile,
      ),
    };
    return AdminStatusBadge(
      label: status.translate,
      icon: icon,
      color: color,
      soft: soft,
    );
  }
}

String _shopName(OrderApp o) => o.partnerName.isEmpty ? 'Mitra' : o.partnerName;

String _time(DateTime t) => t.toStringFormatted('dd/MM/yyyy HH:mm');
