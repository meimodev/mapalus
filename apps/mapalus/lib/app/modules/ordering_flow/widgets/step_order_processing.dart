import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class StepOrderProcessing extends ConsumerStatefulWidget {
  const StepOrderProcessing({super.key, required this.onBackToHome});

  final VoidCallback onBackToHome;

  @override
  ConsumerState<StepOrderProcessing> createState() =>
      StepOrderProcessingState();
}

class StepOrderProcessingState extends ConsumerState<StepOrderProcessing> {
  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(orderSummaryProvider);
    final cartState = ref.watch(cartProvider);
    final state = summaryAsync.value;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: BaseSize.w32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Loading State ────────────────────────────────────────────
            const SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                color: BaseColor.accent,
                strokeWidth: 3,
              ),
            ),
            Gap.h24,
            Text(
              'Memproses pesanan Anda...',
              style: BaseTypography.heading,
              textAlign: TextAlign.center,
            ),
            Gap.h8,
            Text(
              'Mohon tunggu sebentar',
              style: BaseTypography.small.toMuted,
              textAlign: TextAlign.center,
            ),

            Gap.h32,

            // ── Order Preview ────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(BaseSize.w16),
              decoration: BoxDecoration(
                color: BaseColor.surface,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                border: Border.all(color: BaseColor.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${cartState.productOrders.length} produk',
                    style: BaseTypography.small,
                  ),
                  Gap.h4,
                  Text(
                    cartState.price,
                    style: BaseTypography.bodyMedium.bold.toAccent,
                  ),
                  if (state?.deliveryLocation != null) ...[
                    Gap.h8,
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: BaseColor.muted,
                        ),
                        Gap.w4,
                        Expanded(
                          child: Text(
                            state!.deliveryLocation!.place,
                            style: BaseTypography.small.toMuted,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (state?.deliveryTimeText != null) ...[
                    Gap.h4,
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: BaseColor.muted,
                        ),
                        Gap.w4,
                        Text(
                          state!.deliveryTimeText!,
                          style: BaseTypography.small.toMuted,
                        ),
                      ],
                    ),
                  ],
                  if (state?.paymentMethodText != null) ...[
                    Gap.h4,
                    Row(
                      children: [
                        const Icon(
                          Icons.payments_outlined,
                          size: 14,
                          color: BaseColor.muted,
                        ),
                        Gap.w4,
                        Text(
                          state!.paymentMethodText!,
                          style: BaseTypography.small.toMuted,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            Gap.h32,

            // ── Place Order Button ───────────────────────────────────────
            GestureDetector(
              onTap: () => _placeOrder(cartState, state),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                decoration: BoxDecoration(
                  color: BaseColor.accent,
                  borderRadius:
                      BorderRadius.circular(BaseSize.radiusMd),
                ),
                child: Center(
                  child: Text(
                    'Konfirmasi & Pesan',
                    style: BaseTypography.button.copyWith(
                      color: BaseColor.background,
                    ),
                  ),
                ),
              ),
            ),

            Gap.h12,
          ],
        ),
      ),
    );
  }

  Future<void> _placeOrder(
    CartState cartState,
    OrderSummaryState? state,
  ) async {
    if (state == null || state.deliveryLocation == null ||
        state.deliveryTime == null || state.paymentMethod == null) {
      return;
    }

    final now = DateTime.now();
    final note = cartState.note.isNotEmpty ? cartState.note : '';

    final order = OrderApp(
      id: '',
      products: cartState.productOrders,
      partnerId: cartState.productOrders.isNotEmpty
          ? cartState.productOrders.first.product.partnerId
          : '',
      status: OrderStatus.placed,
      lastUpdate: now,
      createdAt: now,
      note: note,
      orderBy: state.user ?? const UserApp(
        documentId: '',
        name: 'Pengguna',
        phone: '',
        uid: '',
      ),
      payment: Payment(
        id: '',
        orderId: '',
        method: state.paymentMethod!,
        status: PaymentStatus.placed,
        lastUpdate: now,
        amount: state.total,
        createdAt: now,
      ),
      delivery: OrderDelivery(
        id: '',
        orderId: '',
        weight: state.productWeight,
        price: state.deliveryFee,
        distance: state.distance,
        status: DeliveryStatus.placed,
        selectedTime: state.deliveryTime!,
        selectedDate: now,
        lastUpdate: now,
        destination: state.deliveryLocation!,
      ),
      voucher: state.voucher,
    );

    try {
      final orderRepo = ref.read(orderRepoProvider);
      final createdOrder = await orderRepo.createOrder(
        PostOrderRequest(order: order),
      );

      orderRepo.clearLocalProductOrders();
      orderRepo.clearLocalNote();

      if (!mounted) return;
      _showSuccess(context, createdOrder.id.isNotEmpty ? createdOrder.id : '#ORD-${now.millisecondsSinceEpoch}');
    } catch (e) {
      if (!mounted) return;
      _showError(context, e.toString());
    }
  }

  void _showSuccess(BuildContext context, String orderId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: BaseColor.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        ),
        child: Padding(
          padding: EdgeInsets.all(BaseSize.w24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: BaseColor.successPill,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: BaseColor.success,
                  size: 36,
                ),
              ),
              Gap.h16,
              Text(
                'Pesanan Berhasil Dibuat!',
                style: BaseTypography.heading,
                textAlign: TextAlign.center,
              ),
              Gap.h8,
              Text(
                orderId,
                style: BaseTypography.mono.toMuted,
              ),
              Gap.h20,
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onBackToHome();
                },
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
                  decoration: BoxDecoration(
                    color: BaseColor.accent,
                    borderRadius:
                        BorderRadius.circular(BaseSize.radiusMd),
                  ),
                  child: Center(
                    child: Text(
                      'Lihat Pesanan Saya',
                      style: BaseTypography.button.copyWith(
                        color: BaseColor.background,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: BaseTypography.small,
        ),
        backgroundColor: BaseColor.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
