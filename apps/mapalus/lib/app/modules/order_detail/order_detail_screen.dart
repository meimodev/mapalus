import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'order_detail_controller.dart';

/// Order detail / live tracking — Mapalus Revamp `screens-pesanan-profil.jsx`
/// ScrPesananDetailAktif.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, this.order});

  final OrderApp? order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialOrder = order;
    if (initialOrder == null) {
      return Scaffold(
        backgroundColor: context.colors.canvas,
        appBar: const MAppBar(title: 'Detail pesanan'),
        body: const MEmptyState(
          icon: Icons.inbox_outlined,
          title: 'Pesanan tidak ditemukan',
          subtitle: 'Buka pesanan dari daftar Pesanan.',
        ),
      );
    }

    final stateAsync = ref.watch(orderDetailProvider(initialOrder));

    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Detail pesanan'),
      body: stateAsync.when(
        loading: () => const Center(child: MLoading()),
        error: (e, _) => Padding(
          padding: EdgeInsets.all(20.w),
          child: MEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Gagal memuat',
            subtitle: AppException.messageOf(e),
          ),
        ),
        data: (state) {
          final order = state.order;
          final status = order.status;
          final isActive = status.isActive;
          final canTrack =
              isActive &&
              status != OrderStatus.delivered &&
              order.delivery != null;

          return ListView(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
            children: [
              MToast(
                tone: status == OrderStatus.canceled
                    ? MToastTone.danger
                    : status == OrderStatus.finished
                    ? MToastTone.success
                    : MToastTone.info,
                title: _statusTitle(status),
                message: _statusBlurb(order),
                icon: _statusIcon(status),
              ),
              if (canTrack) ...[
                SizedBox(height: 16.h),
                MButton(
                  full: true,
                  label: 'Lacak di peta',
                  leading: const Icon(Icons.map_rounded),
                  onPressed: () => ref
                      .read(orderDetailProvider(initialOrder).notifier)
                      .onPressedViewMaps(order),
                ),
              ],
              SizedBox(height: 20.h),
              const MSectionHeader(label: 'Status', padding: EdgeInsets.zero),
              SizedBox(height: 8.h),
              MCard(
                child: MStatusTimeline(
                  activeIndex: _statusIndex(status),
                  steps: [
                    const MTimelineStep(title: 'Pesanan diterima'),
                    const MTimelineStep(title: 'Sedang diproses penjual'),
                    MTimelineStep(
                      title:
                          status == OrderStatus.delivered ||
                              status == OrderStatus.finished
                          ? 'Pesanan telah diantar'
                          : 'Kurir dalam perjalanan',
                    ),
                    const MTimelineStep(title: 'Pesanan selesai'),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              const MSectionHeader(label: 'Penjual', padding: EdgeInsets.zero),
              SizedBox(height: 8.h),
              MCard(
                child: Row(
                  children: [
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.storefront_rounded,
                        color: context.colors.inkHi,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        order.partnerName.isEmpty ? '—' : order.partnerName,
                        style: context.text.bodyStrong,
                      ),
                    ),
                  ],
                ),
              ),
              if (order.driverId.isNotEmpty) ...[
                SizedBox(height: 20.h),
                const MSectionHeader(label: 'Kurir', padding: EdgeInsets.zero),
                SizedBox(height: 8.h),
                MCard(
                  child: Row(
                    children: [
                      Container(
                        width: 40.w,
                        height: 40.w,
                        decoration: BoxDecoration(
                          color: context.colors.brandSoft,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.delivery_dining_rounded,
                          color: context.colors.brandInk,
                          size: 20,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          order.driverName.isEmpty ? 'Kurir' : order.driverName,
                          style: context.text.bodyStrong,
                        ),
                      ),
                      if (order.driverPhone.isNotEmpty)
                        IconButton(
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: order.driverPhone),
                          ),
                          icon: Icon(
                            Icons.phone_rounded,
                            color: context.colors.brandInk,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 20.h),
              const MSectionHeader(
                label: 'Pengantaran',
                padding: EdgeInsets.zero,
              ),
              SizedBox(height: 8.h),
              MCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: context.colors.brandSoft,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.location_on_outlined,
                            color: context.colors.brandInk,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.delivery?.destination.place ?? '—',
                                style: context.text.bodyMedium,
                              ),
                              if (order.delivery?.destination.detail
                                  case final detail? when detail.isNotEmpty)
                                Text(detail, style: context.text.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (order.delivery != null) ...[
                      SizedBox(height: 12.h),
                      Container(height: 1, color: context.colors.border),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Container(
                            width: 40.w,
                            height: 40.w,
                            decoration: BoxDecoration(
                              color: context.colors.brandSoft,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.access_time_rounded,
                              color: context.colors.brandInk,
                              size: 20,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Text(
                              order.delivery!.deliveryTimeLabel,
                              style: context.text.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              const MSectionHeader(
                label: 'Item pesanan',
                padding: EdgeInsets.zero,
              ),
              SizedBox(height: 8.h),
              MCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < order.products.length; i++)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          border: i == order.products.length - 1
                              ? null
                              : Border(
                                  bottom: BorderSide(
                                    color: context.colors.border,
                                  ),
                                ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              constraints: BoxConstraints(minWidth: 28.w),
                              padding: EdgeInsets.only(right: 6.w),
                              child: Text(
                                '${order.products[i].quantity.toStringWithoutPointZeroTrail()}×',
                                style: context.text.bodyStrong.copyWith(
                                  color: context.colors.brandInk,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                order.products[i].product.name,
                                style: context.text.body,
                              ),
                            ),
                            Text(
                              order.products[i].totalPrice
                                  .formatNumberToCurrency(),
                              style: context.text.bodyStrong.tabular,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              Builder(
                builder: (_) {
                  final discount = order.discount;
                  return MCard(
                    child: Column(
                      children: [
                        _kv(
                          context,
                          'Subtotal',
                          order.foodPrice.formatNumberToCurrency(),
                        ),
                        SizedBox(height: 8.h),
                        _kv(
                          context,
                          'Ongkos kirim',
                          order.deliveryFee.formatNumberToCurrency(),
                        ),
                        if (order.serviceFee > 0) ...[
                          SizedBox(height: 8.h),
                          _kv(
                            context,
                            'Biaya layanan',
                            order.serviceFee.formatNumberToCurrency(),
                          ),
                        ],
                        if (discount > 0) ...[
                          SizedBox(height: 8.h),
                          _kv(
                            context,
                            'Diskon',
                            '-${discount.formatNumberToCurrency()}',
                            valueColor: context.colors.brandInk,
                          ),
                        ],
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          child: Container(
                            height: 1,
                            color: context.colors.border,
                          ),
                        ),
                        _kv(
                          context,
                          'Total',
                          order.totalAmount.formatNumberToCurrency(),
                          bold: true,
                        ),
                      ],
                    ),
                  );
                },
              ),
              // Rate button drives the delivered→finished transition (ADR-0005):
              // the consumer's Penilaian *is* the confirm-receipt. Stays open
              // after a 24h auto-finish backstop (finished with no rating yet).
              if (status == OrderStatus.delivered ||
                  (status == OrderStatus.finished && order.rating == null)) ...[
                SizedBox(height: 20.h),
                MButton(
                  full: true,
                  label: 'Beri rating pesanan',
                  leading: const Icon(Icons.star_rounded),
                  onPressed: () =>
                      context.pushNamed(Routes.orderRating, extra: order),
                ),
              ],
              if (status == OrderStatus.placed) ...[
                SizedBox(height: 20.h),
                MButton(
                  full: true,
                  variant: MButtonVariant.tertiary,
                  label: 'Batalkan pesanan',
                  onPressed: () => showSimpleConfirmationDialogWidget(
                    context: context,
                    action: 'membatalkan pesanan ini',
                    onPressedPositive: () => tryOrTell(
                      context,
                      () => ref.read(orderRepoProvider).cancelMyOrder(order.id),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _kv(
    BuildContext context,
    String k,
    String v, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          k,
          style: bold
              ? context.text.bodyStrong
              : context.text.body.copyWith(color: context.colors.ink),
        ),
        Text(
          v,
          style: (bold ? context.text.h3 : context.text.bodyStrong).tabular
              .copyWith(color: valueColor ?? context.colors.inkHi),
        ),
      ],
    );
  }

  int _statusIndex(OrderStatus s) {
    switch (s) {
      case OrderStatus.placed:
        return 0;
      case OrderStatus.accepted:
        return 1;
      case OrderStatus.claimed:
        return 1;
      case OrderStatus.inTransit:
        return 2;
      case OrderStatus.delivered:
        return 2;
      case OrderStatus.finished:
        return 3;
      case OrderStatus.canceled:
      case OrderStatus.rejected:
        return 0;
    }
  }

  String _statusTitle(OrderStatus s) {
    switch (s) {
      case OrderStatus.canceled:
      case OrderStatus.rejected:
        return 'Pesanan dibatalkan';
      case OrderStatus.finished:
        return 'Pesanan selesai';
      case OrderStatus.delivered:
        return 'Pesanan telah diantar';
      case OrderStatus.inTransit:
        return 'Kurir dalam perjalanan';
      case OrderStatus.claimed:
        return 'Kurir ditugaskan';
      case OrderStatus.accepted:
        return 'Sedang diproses';
      case OrderStatus.placed:
        return 'Pesanan diterima';
    }
  }

  String _statusBlurb(OrderApp order) {
    switch (order.status) {
      case OrderStatus.canceled:
      case OrderStatus.rejected:
        return order.cancelReason.isEmpty
            ? 'Pesanan ini sudah dibatalkan.'
            : 'Alasan: ${order.cancelReason}';
      case OrderStatus.finished:
        return 'Selamat menikmati! Bantu beri rating pesanan ini.';
      case OrderStatus.delivered:
        return 'Beri penilaianmu untuk menyelesaikan pesanan ini.';
      case OrderStatus.inTransit:
        return 'Kurir sudah ambil pesananmu, sedang menuju lokasi.';
      case OrderStatus.claimed:
        return 'Kurir sudah ditugaskan dan akan menjemput pesananmu.';
      case OrderStatus.accepted:
        return 'Penjual sedang menyiapkan pesananmu.';
      case OrderStatus.placed:
        return 'Penjual akan segera mengkonfirmasi pesananmu.';
    }
  }

  IconData _statusIcon(OrderStatus s) {
    switch (s) {
      case OrderStatus.canceled:
      case OrderStatus.rejected:
        return Icons.cancel_outlined;
      case OrderStatus.finished:
        return Icons.check_circle_outline_rounded;
      case OrderStatus.delivered:
        return Icons.delivery_dining_rounded;
      case OrderStatus.inTransit:
        return Icons.delivery_dining_rounded;
      case OrderStatus.claimed:
        return Icons.assignment_ind_rounded;
      case OrderStatus.accepted:
        return Icons.outdoor_grill_rounded;
      case OrderStatus.placed:
        return Icons.inbox_rounded;
    }
  }
}
