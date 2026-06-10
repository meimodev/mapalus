import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:uuid/uuid.dart';

/// Final step: the order is already confirmed on the summary ("Pesan sekarang").
/// This step **auto-submits once on entry** and shows real progress — there is
/// no second confirm button. The submit future is created exactly once (one-shot)
/// and drives the whole UI: spinner while pending, success when done, retry on
/// error. The cart is cleared only after the server accepts the order
/// (inside [OrderingNotifier.placeOrder]), so a failed attempt keeps the basket.
class StepOrderProcessing extends ConsumerStatefulWidget {
  const StepOrderProcessing({super.key, required this.onBackToHome});

  final VoidCallback onBackToHome;

  @override
  ConsumerState<StepOrderProcessing> createState() =>
      StepOrderProcessingState();
}

class StepOrderProcessingState extends ConsumerState<StepOrderProcessing> {
  Future<OrderApp>? _placement;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _submit());
  }

  void _submit() {
    final cart = ref.read(cartProvider);
    final state = ref.read(orderSummaryProvider).value;

    if (state == null ||
        state.deliveryLocation == null ||
        state.deliveryTime == null ||
        state.paymentMethod == null ||
        cart.productOrders.isEmpty) {
      return; // guarded by the summary's canOrder gate; nothing to submit.
    }

    setState(() {
      _placement = ref
          .read(orderingProvider.notifier)
          .placeOrder(_buildOrder(cart, state));
    });
  }

  OrderApp _buildOrder(CartState cart, OrderSummaryState state) {
    final now = DateTime.now();
    final products = cart.productOrders;

    // Single-partner invariant (ADR-0002): a basket holds one partner's products.
    final partnerId = products.first.product.partnerId;
    assert(
      products.every((po) => po.product.partnerId == partnerId),
      'Cart spans multiple partners — unsupported (single-partner invariant).',
    );

    return OrderApp(
      id: const Uuid().v4(),
      products: products,
      partnerId: partnerId,
      partnerName: state.partner?.name ?? '',
      status: OrderStatus.placed,
      lastUpdate: now,
      createdAt: now,
      totalAmount: state.total(cart),
      deliveryFee: state.effectiveDeliveryFee(cart),
      note: cart.note,
      orderBy:
          state.user ??
          const UserApp(documentId: '', name: 'Pengguna', phone: '', uid: ''),
      payment: Payment(
        id: '',
        orderId: '',
        method: state.paymentMethod!,
        status: PaymentStatus.placed,
        lastUpdate: now,
        amount: state.total(cart),
        createdAt: now,
      ),
      delivery: OrderDelivery(
        id: '',
        orderId: '',
        weight: cart.productWeight,
        price: state.effectiveDeliveryFee(cart),
        distance: state.computeDistance(),
        status: DeliveryStatus.placed,
        selectedTime: state.deliveryTime!,
        selectedDate: state.deliveryTime!.nextOccurrence(now),
        lastUpdate: now,
        destination: state.deliveryLocation!,
      ),
      voucher: cart.voucher,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: FutureBuilder<OrderApp>(
        future: _placement,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData) {
            final id = snapshot.data!.id;
            return _Success(
              orderId: id.isNotEmpty
                  ? id
                  : '#ORD-${DateTime.now().millisecondsSinceEpoch}',
              onSeeOrders: widget.onBackToHome,
            );
          }
          if (snapshot.hasError) {
            return _Failure(
              message: snapshot.error.toString(),
              onRetry: _submit,
              onBack: widget.onBackToHome,
            );
          }
          return const _Processing();
        },
      ),
    );
  }
}

class _Processing extends StatelessWidget {
  const _Processing();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              color: BaseColor.brand,
              strokeWidth: 3,
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            'Memproses pesanan Anda...',
            style: BaseTypography.h3,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8.h),
          Text(
            'Mohon tunggu sebentar',
            style: BaseTypography.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Success extends StatelessWidget {
  const _Success({required this.orderId, required this.onSeeOrders});

  final String orderId;
  final VoidCallback onSeeOrders;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: BaseColor.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: BaseColor.success,
              size: 36,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Pesanan berhasil dibuat!',
            style: BaseTypography.h3,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8.h),
          Text(orderId, style: BaseTypography.caption),
          SizedBox(height: 24.h),
          MButton(
            full: true,
            size: MButtonSize.lg,
            label: 'Lihat pesanan saya',
            onPressed: onSeeOrders,
          ),
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: BaseColor.dangerSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: BaseColor.danger,
              size: 36,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Gagal membuat pesanan',
            style: BaseTypography.h3,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8.h),
          Text(
            message,
            style: BaseTypography.caption,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 24.h),
          MButton(
            full: true,
            size: MButtonSize.lg,
            label: 'Coba lagi',
            onPressed: onRetry,
          ),
          SizedBox(height: 8.h),
          MButton(
            full: true,
            size: MButtonSize.lg,
            variant: MButtonVariant.tertiary,
            label: 'Kembali',
            onPressed: onBack,
          ),
        ],
      ),
    );
  }
}
