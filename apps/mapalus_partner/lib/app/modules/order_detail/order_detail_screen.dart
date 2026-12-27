import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_controller.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/widgets.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOrder = ref.watch(orderDetailProvider(orderId));
    final userId = ref.watch(currentUserProvider.select((user) => user?.id));

    return asyncOrder.when(
      skipError: true, // keep what we have while it retries
      loading: () =>
          _buildShell(context, body: const Center(child: MLoading())),
      error: (e, _) => _buildShell(
        context,
        body: Center(
          child: MEmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Gagal memuat pesanan',
            subtitle: AppException.messageOf(e),
          ),
        ),
      ),
      data: (order) => _buildShell(
        context,
        body: Column(
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w24,
                  vertical: BaseSize.h16,
                ),
                children: [
                  _HeaderSection(order: order),
                  Gap.h12,
                  OrderStatusTimeline(order: order),
                  Gap.h12,
                  if (order.status == OrderStatus.claimed &&
                      order.driverId == userId) ...[
                    _PickupSection(order: order),
                    Gap.h12,
                  ],
                  _CustomerSection(order: order),
                  Gap.h12,
                  _ProductListSection(order: order),
                  Gap.h12,
                  _OrderSummarySection(order: order),
                  Gap.h12,
                  _PaymentSection(order: order),
                  if (order.delivery != null) ...[
                    Gap.h12,
                    _DeliverySection(delivery: order.delivery!),
                  ],
                  if (order.note.isNotEmpty) ...[
                    Gap.h12,
                    _NoteSection(note: order.note),
                  ],
                  if (order.rating != null) ...[
                    Gap.h12,
                    _RatingSection(rating: order.rating!),
                  ],
                  if (order.voucher != null) ...[
                    Gap.h12,
                    _VoucherSection(voucher: order.voucher!),
                  ],
                  Gap.h24,
                ],
              ),
            ),
            OrderActionBar(order: order),
          ],
        ),
      ),
    );
  }

  Widget _buildShell(BuildContext context, {required Widget body}) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Detail Pesanan', center: true),
      body: body,
    );
  }
}

/// Status → DS badge tone/label, shared by header + payment sections.
({String label, MBadgeTone tone}) _orderBadge(OrderStatus status) =>
    switch (status) {
      OrderStatus.placed => (label: 'Menunggu', tone: MBadgeTone.warning),
      OrderStatus.accepted => (label: 'Diproses', tone: MBadgeTone.info),
      OrderStatus.claimed => (label: 'Kurir ditugaskan', tone: MBadgeTone.info),
      OrderStatus.inTransit => (label: 'Diantar kurir', tone: MBadgeTone.brand),
      OrderStatus.delivered => (label: 'Diantar', tone: MBadgeTone.brand),
      OrderStatus.finished => (label: 'Selesai', tone: MBadgeTone.success),
      OrderStatus.rejected => (label: 'Ditolak', tone: MBadgeTone.danger),
      OrderStatus.canceled => (label: 'Dibatalkan', tone: MBadgeTone.neutral),
    };

// ── Header ──────────────────────────────────────────────────────────────────

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEEE, dd MMMM yyyy • HH:mm', 'id');
    final badge = _orderBadge(order.status);
    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                  style: BaseTypography.mono.copyWith(
                    fontSize: 14,
                    color: BaseColor.foreground,
                  ),
                ),
              ),
              MBadge(label: badge.label, tone: badge.tone, dense: true),
            ],
          ),
          Gap.h4,
          Text(
            fmt.format(order.createdAt),
            style: BaseTypography.small.toMuted,
          ),
        ],
      ),
    );
  }
}

// ── Customer ────────────────────────────────────────────────────────────────

class _CustomerSection extends StatelessWidget {
  const _CustomerSection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    return OrderSectionCard(
      label: 'PELANGGAN',
      icon: Icons.person_outline_rounded,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: BaseColor.accentSubtle,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                order.orderBy.name.isNotEmpty
                    ? order.orderBy.name[0].toUpperCase()
                    : '?',
                style: BaseTypography.heading.toAccent,
              ),
            ),
          ),
          Gap.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.orderBy.name, style: BaseTypography.bodyMedium),
                Text(order.orderBy.phone, style: BaseTypography.small.toMuted),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: order.orderBy.phone));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Nomor disalin'),
                  backgroundColor: BaseColor.surface,
                  duration: Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              padding: EdgeInsets.all(BaseSize.w8),
              decoration: BoxDecoration(
                color: BaseColor.accentSubtle,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
              child: const Icon(
                Icons.copy_rounded,
                size: 16,
                color: BaseColor.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Product list ────────────────────────────────────────────────────────────

class _ProductListSection extends StatelessWidget {
  const _ProductListSection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'id');
    return OrderSectionCard(
      label: 'PRODUK (${order.products.length})',
      icon: Icons.shopping_bag_outlined,
      child: Column(
        children: order.products.map((po) {
          return Padding(
            padding: EdgeInsets.only(bottom: BaseSize.h8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: BaseColor.accentSubtle,
                    borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                  ),
                  child: Center(
                    child: Text(
                      '${po.quantity.toStringWithoutPointZeroTrail()}x',
                      style: BaseTypography.small.toAccent.bold,
                    ),
                  ),
                ),
                Gap.w8,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(po.product.name, style: BaseTypography.bodyMedium),
                      Text(
                        'Rp ${fmt.format(po.product.price.toInt())} / item',
                        style: BaseTypography.small.toMuted,
                      ),
                    ],
                  ),
                ),
                Text(
                  'Rp ${fmt.format(po.totalPrice.toInt())}',
                  style: BaseTypography.body.toAccent.bold,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Order summary ───────────────────────────────────────────────────────────

/// A shop sees what it earns; a kurir what to collect from the customer.
class _OrderSummarySection extends ConsumerWidget {
  const _OrderSummarySection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kurir = ref.watch(partnerModeProvider) == PartnerMode.kurir;
    final fmt = NumberFormat('#,###', 'id');
    String rp(double amount) => 'Rp ${fmt.format(amount.toInt())}';

    return OrderSectionCard(
      label: 'RINGKASAN',
      icon: Icons.receipt_outlined,
      child: Column(
        children: [
          _summaryRow('Subtotal', rp(order.foodPrice)),
          if (kurir) ...[
            if (order.deliveryFee > 0)
              _summaryRow('Ongkos Kirim', rp(order.deliveryFee)),
            if (order.serviceFee > 0)
              _summaryRow('Biaya layanan', rp(order.serviceFee)),
            if (order.discount > 0)
              _summaryRow(
                'Diskon Voucher',
                '- ${rp(order.discount)}',
                valueColor: BaseColor.success,
              ),
          ] else if (order.commission > 0)
            _summaryRow(
              'Komisi Mapalus (${formatPercent(order.commissionRate)}%)',
              '- ${rp(order.commission)}',
            ),
          Divider(color: BaseColor.border, height: BaseSize.h16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  kurir ? 'Total' : 'Pendapatan toko',
                  style: BaseTypography.bodyMedium.bold,
                ),
              ),
              Text(
                rp(kurir ? order.totalAmount : order.shopIncome),
                style: BaseTypography.heading.toAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: BaseTypography.body.toMuted)),
          Text(
            value,
            style: BaseTypography.body.copyWith(
              color: valueColor ?? BaseColor.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Payment ─────────────────────────────────────────────────────────────────

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.order});
  final OrderApp order;

  String get _methodLabel => switch (order.payment.method) {
    PaymentMethod.cash => 'Tunai atau transfer',
    PaymentMethod.transfer => 'Transfer',
  };

  String get _statusLabel => switch (order.paymentStatus) {
    PaymentStatus.placed => 'Menunggu',
    PaymentStatus.delivered => 'Lunas',
    PaymentStatus.expired => 'Expired',
    PaymentStatus.canceled => 'Dibatalkan',
  };

  MBadgeTone get _statusTone => switch (order.paymentStatus) {
    PaymentStatus.placed => MBadgeTone.warning,
    PaymentStatus.delivered => MBadgeTone.success,
    PaymentStatus.expired => MBadgeTone.danger,
    PaymentStatus.canceled => MBadgeTone.danger,
  };

  @override
  Widget build(BuildContext context) {
    return OrderSectionCard(
      label: 'PEMBAYARAN',
      icon: Icons.payments_outlined,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Metode', style: BaseTypography.body.toMuted),
              Gap.w12,
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      order.payment.method == PaymentMethod.cash
                          ? Icons.money_rounded
                          : Icons.account_balance_rounded,
                      size: 16,
                      color: BaseColor.foreground,
                    ),
                    Gap.w4,
                    Flexible(
                      child: Text(_methodLabel, style: BaseTypography.body),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gap.h4,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Status', style: BaseTypography.body.toMuted),
              MBadge(label: _statusLabel, tone: _statusTone, dense: true),
            ],
          ),
          if (order.payment.transactionRef.isNotEmpty) ...[
            Gap.h4,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ref', style: BaseTypography.body.toMuted),
                Text(order.payment.transactionRef, style: BaseTypography.mono),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// An address with a button that opens it in Google Maps.
class _AddressRow extends StatelessWidget {
  const _AddressRow(this.location);
  final Location location;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.location_on_outlined,
          size: 18,
          color: BaseColor.accent,
        ),
        Gap.w4,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(location.place, style: BaseTypography.bodyMedium),
              if (location.detail.isNotEmpty)
                Text(location.detail, style: BaseTypography.small.toMuted),
            ],
          ),
        ),
        // Both are 0 once the customer has deleted the account.
        if (location.latitude != 0 || location.longitude != 0)
          IconButton(
            tooltip: 'Buka di peta',
            onPressed: () => launchUrl(
              Uri.https('www.google.com', '/maps/search/', {
                'api': '1',
                'query':
                    '${location.latitude},'
                    '${location.longitude}',
              }),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(
              Icons.directions_outlined,
              color: BaseColor.accent,
            ),
          ),
      ],
    );
  }
}

// ── Pickup ──────────────────────────────────────────────────────────────────

class _PickupSection extends ConsumerWidget {
  const _PickupSection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(kurirShopProvider(order.partnerId));
    final location = shop.value?.location;
    return OrderSectionCard(
      label: 'AMBIL DI ${order.partnerName.toUpperCase()}',
      icon: Icons.storefront_outlined,
      child: location != null
          ? _AddressRow(location)
          : Text(
              shop.isLoading ? 'Memuat alamat…' : 'Alamat toko belum tersedia.',
              style: BaseTypography.body.toMuted,
            ),
    );
  }
}

// ── Delivery ────────────────────────────────────────────────────────────────

class _DeliverySection extends StatelessWidget {
  const _DeliverySection({required this.delivery});
  final OrderDelivery delivery;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'id');
    return OrderSectionCard(
      label: 'PENGIRIMAN',
      icon: Icons.local_shipping_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AddressRow(delivery.destination),
          Gap.h8,
          Row(
            children: [
              _infoChip(
                Icons.straighten_rounded,
                '${delivery.distance.toStringAsFixed(1)} km',
              ),
              Gap.w8,
              _infoChip(Icons.schedule_rounded, delivery.deliveryTimeShort),
            ],
          ),
          Gap.h4,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ongkir', style: BaseTypography.body.toMuted),
              Text(
                'Rp ${fmt.format(delivery.price.toInt())}',
                style: BaseTypography.body,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w8, vertical: 3),
      decoration: BoxDecoration(
        color: BaseColor.accentSubtle,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: BaseColor.accent),
          Gap.w4,
          Text(
            text,
            style: BaseTypography.small.copyWith(color: BaseColor.accent),
          ),
        ],
      ),
    );
  }
}

// ── Note ────────────────────────────────────────────────────────────────────

class _NoteSection extends StatelessWidget {
  const _NoteSection({required this.note});
  final String note;

  @override
  Widget build(BuildContext context) {
    return OrderSectionCard(
      label: 'CATATAN',
      icon: Icons.sticky_note_2_outlined,
      child: Text(note, style: BaseTypography.body),
    );
  }
}

// ── Rating ───────────────────────────────────────────────────────────────────

class _RatingSection extends StatelessWidget {
  const _RatingSection({required this.rating});
  final Rating rating;

  @override
  Widget build(BuildContext context) {
    return OrderSectionCard(
      label: 'RATING',
      icon: Icons.star_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(5, (i) {
              return Icon(
                i < rating.rate.round()
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: BaseColor.accent,
                size: 22,
              );
            }),
          ),
          if (rating.message.isNotEmpty) ...[
            Gap.h4,
            Text(rating.message, style: BaseTypography.body),
          ],
        ],
      ),
    );
  }
}

// ── Voucher ──────────────────────────────────────────────────────────────────

class _VoucherSection extends StatelessWidget {
  const _VoucherSection({required this.voucher});
  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'id');
    return OrderSectionCard(
      label: 'VOUCHER',
      icon: Icons.confirmation_num_outlined,
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: BaseSize.w8, vertical: 3),
            decoration: BoxDecoration(
              color: BaseColor.success.withAlpha(25),
              borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              border: Border.all(color: BaseColor.success.withAlpha(60)),
            ),
            child: Text(
              voucher.code,
              style: BaseTypography.mono.copyWith(
                color: BaseColor.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Gap.w12,
          Text(
            '- Rp ${fmt.format(voucher.discount.toInt())}',
            style: BaseTypography.body.copyWith(color: BaseColor.success),
          ),
        ],
      ),
    );
  }
}
