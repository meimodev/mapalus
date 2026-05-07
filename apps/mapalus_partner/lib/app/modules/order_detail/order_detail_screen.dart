import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_controller.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/widgets.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOrder = ref.watch(orderDetailProvider(orderId));

    return asyncOrder.when(
      loading: () => _buildShell(
        context,
        body: const Center(
          child: CircularProgressIndicator(color: BaseColor.accent),
        ),
      ),
      error: (e, _) => _buildShell(
        context,
        body: Center(
          child: Text('Gagal memuat: $e', style: BaseTypography.body.toMuted),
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
      backgroundColor: BaseColor.background,
      appBar: AppBar(
        backgroundColor: BaseColor.background,
        surfaceTintColor: BaseColor.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: BaseColor.foreground,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Detail Pesanan', style: BaseTypography.heading),
        centerTitle: true,
      ),
      body: body,
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEEE, dd MMMM yyyy • HH:mm', 'id');
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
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
              Expanded(
                child: Text(
                  '#${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                  style: BaseTypography.mono.copyWith(
                    fontSize: 14,
                    color: BaseColor.foreground,
                  ),
                ),
              ),
              _StatusBadge(status: order.status),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final OrderStatus status;

  Color get _color => switch (status) {
    OrderStatus.placed => BaseColor.accent,
    OrderStatus.accepted => const Color(0xFF3B82F6),
    OrderStatus.delivered => BaseColor.success,
    OrderStatus.finished => BaseColor.muted,
    OrderStatus.rejected => BaseColor.danger,
    OrderStatus.canceled => BaseColor.danger,
  };

  String get _label => switch (status) {
    OrderStatus.placed => 'Menunggu',
    OrderStatus.accepted => 'Diproses',
    OrderStatus.delivered => 'Diantar',
    OrderStatus.finished => 'Selesai',
    OrderStatus.rejected => 'Ditolak',
    OrderStatus.canceled => 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label,
        style: BaseTypography.small.copyWith(
          color: _color,
          fontWeight: FontWeight.w600,
        ),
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
                      '${po.quantity.toInt()}x',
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

class _OrderSummarySection extends StatelessWidget {
  const _OrderSummarySection({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'id');
    final subtotal = order.products.fold<double>(
      0,
      (acc, po) => acc + po.totalPrice,
    );
    final voucherDiscount = order.voucher?.discount ?? 0;
    final total = order.totalAmount;

    return OrderSectionCard(
      label: 'RINGKASAN',
      icon: Icons.receipt_outlined,
      child: Column(
        children: [
          _summaryRow('Subtotal', 'Rp ${fmt.format(subtotal.toInt())}'),
          if (order.deliveryFee > 0)
            _summaryRow(
              'Ongkos Kirim',
              'Rp ${fmt.format(order.deliveryFee.toInt())}',
            ),
          if (voucherDiscount > 0)
            _summaryRow(
              'Diskon Voucher',
              '- Rp ${fmt.format(voucherDiscount.toInt())}',
              valueColor: BaseColor.success,
            ),
          Divider(color: BaseColor.border, height: BaseSize.h16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: BaseTypography.bodyMedium.bold),
              Text(
                'Rp ${fmt.format(total.toInt())}',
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
          Text(label, style: BaseTypography.body.toMuted),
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
    PaymentMethod.cash => 'Tunai',
    PaymentMethod.transfer => 'Transfer',
  };

  String get _statusLabel => switch (order.payment.status) {
    PaymentStatus.placed => 'Menunggu',
    PaymentStatus.delivered => 'Lunas',
    PaymentStatus.expired => 'Expired',
    PaymentStatus.canceled => 'Dibatalkan',
  };

  Color get _statusColor => switch (order.payment.status) {
    PaymentStatus.placed => BaseColor.accent,
    PaymentStatus.delivered => BaseColor.success,
    PaymentStatus.expired => BaseColor.danger,
    PaymentStatus.canceled => BaseColor.danger,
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
              Row(
                children: [
                  Icon(
                    order.payment.method == PaymentMethod.cash
                        ? Icons.money_rounded
                        : Icons.account_balance_rounded,
                    size: 16,
                    color: BaseColor.foreground,
                  ),
                  Gap.w4,
                  Text(_methodLabel, style: BaseTypography.body),
                ],
              ),
            ],
          ),
          Gap.h4,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Status', style: BaseTypography.body.toMuted),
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
                  style: BaseTypography.small.copyWith(
                    color: _statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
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

// ── Delivery ────────────────────────────────────────────────────────────────

class _DeliverySection extends StatelessWidget {
  const _DeliverySection({required this.delivery});
  final OrderDelivery delivery;

  String get _statusLabel => switch (delivery.status) {
    DeliveryStatus.placed => 'Menunggu',
    DeliveryStatus.picked => 'Dijemput',
    DeliveryStatus.delivered => 'Terkirim',
    DeliveryStatus.canceled => 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'id');
    return OrderSectionCard(
      label: 'PENGIRIMAN',
      icon: Icons.local_shipping_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                    Text(
                      delivery.destination.place,
                      style: BaseTypography.bodyMedium,
                    ),
                    if (delivery.destination.detail.isNotEmpty)
                      Text(
                        delivery.destination.detail,
                        style: BaseTypography.small.toMuted,
                      ),
                  ],
                ),
              ),
            ],
          ),
          Gap.h8,
          Row(
            children: [
              _infoChip(
                Icons.straighten_rounded,
                '${delivery.distance.toStringAsFixed(1)} km',
              ),
              Gap.w8,
              _infoChip(
                Icons.schedule_rounded,
                delivery.selectedTime.name.translate,
              ),
              Gap.w8,
              _infoChip(Icons.local_offer_outlined, _statusLabel),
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
