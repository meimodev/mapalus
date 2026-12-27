import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Final step: the order is already confirmed on the summary ("Pesan sekarang").
/// This step **auto-submits once on entry** and shows real progress — there is
/// no second confirm button. The submit future is created exactly once (one-shot)
/// and drives the whole UI: spinner while pending, success when done, retry on
/// error. The cart is cleared only after the server accepts the order
/// (inside [OrderingNotifier.placeOrder]), so a failed attempt keeps the basket.
class StepOrderProcessing extends ConsumerStatefulWidget {
  const StepOrderProcessing({
    super.key,
    required this.orderId,
    required this.onSeeOrders,
    required this.onBackToSummary,
  });

  final String orderId;
  final VoidCallback onSeeOrders;
  final VoidCallback onBackToSummary;

  @override
  ConsumerState<StepOrderProcessing> createState() =>
      StepOrderProcessingState();
}

class StepOrderProcessingState extends ConsumerState<StepOrderProcessing> {
  Future<OrderApp>? _placement;
  OrderApp? _order;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    final cart = ref.read(cartProvider);
    final state = ref.read(orderSummaryProvider).value;

    if (state == null ||
        state.deliveryLocation == null ||
        state.deliveryTime == null ||
        state.paymentMethod == null ||
        cart.productOrders.isEmpty) {
      return; // guarded by the summary's canOrder gate; nothing to submit.
    }

    _submit(_buildOrder(cart, state));
  }

  void _submit(OrderApp order) => setState(() {
    _order = order;
    _placement = ref.read(orderingProvider.notifier).placeOrder(order)
      ..ignore(); // it may fail before the builder below listens
  });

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
      id: widget.orderId,
      products: products,
      partnerId: partnerId,
      partnerName: state.partner?.name ?? '',
      status: OrderStatus.placed,
      lastUpdate: now,
      createdAt: now,
      totalAmount: state.total(cart),
      deliveryFee: state.effectiveDeliveryFee(cart),
      serviceFee: state.serviceFee,
      note: cart.note,
      orderBy:
          ref.read(currentUserProvider) ??
          const UserApp(id: '', name: 'Pengguna', phone: ''),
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
    // Keeps what was chosen for when the user goes back to change it.
    ref.listen(orderSummaryProvider, (_, _) {});
    return FutureBuilder<OrderApp>(
      future: _placement,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Outcome(
            mark: _Plate(null),
            title: 'Memproses pesanan Anda...',
            message: 'Mohon tunggu sebentar',
          );
        }
        if (snapshot.data case final placed?) {
          // False when an earlier try did arrive and something was changed before sending again.
          final same = placed.sameContentsAs(_order!);
          final shop = placed.partnerName.isEmpty
              ? 'penjual'
              : placed.partnerName;
          return _Outcome(
            mark: const _Plate(Icons.check_rounded, color: _leaf),
            title: same
                ? 'Pesanan berhasil dibuat!'
                : 'Pesanan sudah terkirim sebelumnya',
            message: same
                ? 'Menunggu konfirmasi dari $shop.'
                : 'Perubahan terakhir Anda tidak ikut. Ini pesanan yang terkirim:',
            slip: _Slip(placed),
            actions: [
              MButton(
                full: true,
                size: MButtonSize.lg,
                label: 'Lihat pesanan saya',
                onPressed: widget.onSeeOrders,
              ),
            ],
          );
        }
        final error = snapshot.error!;
        final newTotal = error is AppException && error.code == 'price_changed'
            ? double.tryParse(error.detail ?? '')
            : null;
        final order = _order!;
        return _Outcome(
          mark: const _Plate(Icons.priority_high_rounded, color: _chili),
          title: 'Gagal membuat pesanan',
          message: newTotal == null
              ? AppException.messageOf(error)
              : 'Harga berubah. Total baru '
                    '${newTotal.formatNumberToCurrency()}, sebelumnya '
                    '${order.totalAmount.formatNumberToCurrency()}.',
          actions: [
            MButton(
              full: true,
              size: MButtonSize.lg,
              label: newTotal == null ? 'Coba lagi' : 'Pesan dengan harga baru',
              onPressed: () => _submit(
                newTotal == null
                    ? order
                    : order.copyWith(totalAmount: newTotal),
              ),
            ),
            SizedBox(height: 8.h),
            MButton(
              full: true,
              size: MButtonSize.lg,
              variant: MButtonVariant.tertiary,
              label: 'Kembali',
              onPressed: widget.onBackToSummary,
            ),
          ],
        );
      },
    );
  }
}

// Dark enough to read on the cream of the plate and the slip.
const _leaf = Color(0xFF35523F);
const _chili = Color(0xFF7A2E22);

/// How the order is doing, with what can be done about it at the foot of the screen.
class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.mark,
    required this.title,
    required this.message,
    this.slip,
    this.actions = const [],
  });

  final Widget mark;
  final String title;
  final String message;
  final Widget? slip;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 24.h),
            child: Column(
              children: [
                mark,
                SizedBox(height: 20.h),
                // Read out when it changes, because nobody tapped anything.
                Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    style: context.text.displayMd.copyWith(
                      fontSize: 24.sp,
                      height: 1.25,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  message,
                  style: context.text.body,
                  textAlign: TextAlign.center,
                ),
                if (slip case final slip?) ...[SizedBox(height: 24.h), slip],
              ],
            ),
          ),
        ),
      ),
      if (actions.isNotEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 12.h),
          child: Column(children: actions),
        ),
    ],
  );
}

/// The plate of the dish cards, with a sign on it instead of an initial. Without one it is
/// still being served.
class _Plate extends StatelessWidget {
  const _Plate(this.icon, {this.color});

  final IconData? icon;

  /// Deep amber when not given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.colors.brandLo;
    return SizedBox.square(
      dimension: 112.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 96.w,
            height: 96.w,
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: context.colors.paper,
              shape: BoxShape.circle,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Center(
                child: icon == null
                    ? MLoading(color: color)
                    : Icon(icon, size: 36.w, color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The order as a paper slip.
class _Slip extends StatelessWidget {
  const _Slip(this.order);

  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final id = order.id;
    return ClipPath(
      clipper: const _TornEdge(),
      child: Container(
        width: double.infinity,
        color: context.colors.paper,
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
        child: Column(
          children: [
            // As the shop sees it, so both can name the same order.
            _line(
              context,
              'Kode',
              '#${id.length > 8 ? id.substring(0, 8) : id}',
            ),
            _line(
              context,
              'Pesanan',
              order.products.map((item) => item.product.name).join(', '),
            ),
            if (order.delivery case final delivery?)
              _line(context, 'Diantar', delivery.deliveryTimeLabel),
            Divider(
              height: 17.h,
              color: context.colors.onPaper.withValues(alpha: 0.2),
            ),
            _line(
              context,
              'Total',
              order.totalAmount.formatNumberToCurrency(),
              strong: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(
    BuildContext context,
    String label,
    String value, {
    bool strong = false,
  }) => Padding(
    padding: EdgeInsets.symmetric(vertical: 4.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.body.copyWith(
            color: context.colors.onPaper.withValues(alpha: 0.84),
          ),
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: Text(
            value,
            style: (strong ? context.text.h3.tabular : context.text.bodyStrong)
                .copyWith(color: context.colors.onPaper),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    ),
  );
}

/// Scallops along the bottom, like the awning over a shop.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const count = 20;
    final width = size.width / count;
    final path = Path()
      ..addRRect(
        RRect.fromLTRBAndCorners(
          0,
          0,
          size.width,
          size.height - width / 2,
          topLeft: const Radius.circular(12),
          topRight: const Radius.circular(12),
        ),
      );
    for (var i = 0; i < count; i++) {
      path.addOval(Rect.fromLTWH(i * width, size.height - width, width, width));
    }
    return path;
  }

  @override
  bool shouldReclip(_TornEdge old) => false;
}
