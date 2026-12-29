import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';
import 'balances_screen.dart' show CloseUnpaidDialog;
import 'partners_screen.dart' show partnerProvider;

/// Pemantauan order — an operator reads who to call, and the shop or courier acts in their own app
/// (CONTEXT.md "Admin is not an order actor"). The one step here closes an order nobody paid for.
///
/// By tab, see [_filters].
final _ordersProvider = StreamProvider.autoDispose
    .family<ListPage<OrderApp>, int>((ref, filter) {
      final now = DateTime.now();
      final window = ref.watch(listWindowProvider(_listOf(filter)));
      return ref
          .watch(orderRepoProvider)
          .readOrdersStream(
            GetOrdersRequest(
              statuses: _filters[filter].$2,
              limit: window.rows + 1,
              dateRange: DateTimeRange(
                start: now.subtract(const Duration(days: 30)),
                // Open-ended, for a console that stays open for days.
                end: now.add(const Duration(days: 365)),
              ),
            ),
          )
          .map((loaded) => pageOf(loaded, window));
    });

String _listOf(int filter) => 'orders-$filter';

/// One order, whether or not the list has loaded it.
final _orderProvider = StreamProvider.autoDispose.family<OrderApp, String>(
  (ref, id) => ref.watch(orderRepoProvider).readOrderDetailStream(id),
);

const _filters = <(String, Set<OrderStatus>)>[
  ('Semua', {}),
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
    final ordersAsync = ref.watch(_ordersProvider(_filter));
    return Padding(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminSegmented(
            selected: _filter,
            onChanged: (i) => setState(() {
              _filter = i;
              _selectedId = null;
            }),
            segments: [for (final (label, _) in _filters) AdminSegment(label)],
          ),
          const SizedBox(height: AdminSpace.x5),
          Expanded(
            child: ordersAsync.when(
              // Keep what we have while it retries or loads more.
              skipError: true,
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => AdminEmptyState(
                icon: Icons.error_outline,
                title: 'Gagal memuat order',
                subtitle: AppException.messageOf(e),
              ),
              data: (page) =>
                  _content(page, loadingMore: ordersAsync.isLoading),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(ListPage<OrderApp> page, {required bool loadingMore}) {
    final orders = page.rows;
    if (orders.isEmpty) {
      return const AdminEmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Tidak ada order',
        subtitle: 'Belum ada order dengan status ini dalam 30 hari terakhir.',
      );
    }
    // The order being read stays, also when newer ones push it out of the list.
    final id = _selectedId;
    final selected =
        (id == null
            ? null
            : ref.watch(_orderProvider(id)).value ??
                  orders.where((o) => o.id == id).firstOrNull) ??
        orders.first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 360,
          child: _OrderList(
            orders: orders,
            selectedId: selected.id,
            onSelect: (o) => setState(() => _selectedId = o.id),
            footer: page.more
                ? LoadMoreButton(_listOf(_filter), loading: loadingMore)
                : null,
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
    this.footer,
  });

  final List<OrderApp> orders;
  final Widget? footer;
  final String selectedId;
  final ValueChanged<OrderApp> onSelect;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(AdminSpace.x2),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: orders.length + (footer == null ? 0 : 1),
        itemBuilder: (_, i) {
          if (i == orders.length) return footer;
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
    final shopPhone = ref.watch(partnerProvider(order.partnerId)).value?.phone;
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
