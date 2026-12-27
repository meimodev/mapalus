import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/step_frame.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Cart review — Mapalus Revamp `screens-flows.jsx` ScrCart + voucher chip
/// from `screens-extras.jsx`.
class StepCartReview extends ConsumerStatefulWidget {
  const StepCartReview({super.key, required this.onNext, required this.onBack});

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  ConsumerState<StepCartReview> createState() => _StepCartReviewState();
}

class _StepCartReviewState extends ConsumerState<StepCartReview> {
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController(text: ref.read(cartProvider).note);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  /// Removes [po] (at [index]) and offers an "Urungkan" undo. The undo restores
  /// the item at its original position, plus any voucher the emptying delete
  /// dropped (cart-stage voucher is usually null; the Summary step owns it).
  void _removeItem(ProductOrder po, int index) {
    final notifier = ref.read(cartProvider.notifier);
    final clearedVoucher = ref.read(cartProvider).productOrders.length == 1
        ? ref.read(cartProvider).voucher
        : null;
    notifier.onPressedItemDelete(po);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${po.product.name} dihapus',
            style: context.text.small.copyWith(color: context.colors.inkHi),
          ),
          // With an action it would stay for good, on top of "Lanjutkan".
          persist: false,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Urungkan',
            textColor: context.colors.brandInk,
            onPressed: () => notifier.insertProductAt(
              po,
              index,
              restoreVoucher: clearedVoucher,
            ),
          ),
        ),
      );
  }

  void _changeQuantity(ProductOrder po, double quantity) => ref
      .read(cartProvider.notifier)
      .onChangedQuantity(
        po.copyWith(
          quantity: quantity,
          totalPrice: lineTotal(quantity, po.product.price),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final items = cartState.productOrders;
    final isEmpty = items.isEmpty;

    // Voucher is a Summary-step concern; the cart shows a plain subtotal.
    final subtotal = cartState.productPrice;
    final totalWeight = cartState.productWeight;
    final count = items.fold(0, (sum, po) => sum + po.quantity.toInt());
    final shop = ref
        .watch(foodProvider)
        .value
        ?.partners
        .where((shop) => cartState.isFor(shop.id))
        .firstOrNull;

    return Column(
      children: [
        StepHeader(
          title: 'Keranjang',
          shopName: shop?.name,
          onBack: widget.onBack,
        ),
        SizedBox(height: 16.h),
        Expanded(
          child: isEmpty
              ? const MEmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Keranjang kosong',
                  subtitle: 'Tambahkan produk terlebih dahulu.',
                )
              : ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
                  children: [
                    for (final (index, po) in items.indexed) ...[
                      BasketRow(
                        order: po,
                        onRemove: () => _removeItem(po, index),
                        stepper: MQtyStepper(
                          qty: po.quantity.toInt(),
                          onAdd: po.product.hasStockFor(po.quantity + 1)
                              ? () => _changeQuantity(po, po.quantity + 1)
                              : null,
                          // The last one goes the way of the bin, with its undo.
                          onSub: () => po.quantity > 1
                              ? _changeQuantity(po, po.quantity - 1)
                              : _removeItem(po, index),
                        ),
                      ),
                      SizedBox(height: 14.h),
                    ],
                    SizedBox(height: 4.h),
                    MField(
                      label: 'Catatan untuk penjual',
                      placeholder: 'Tidak pedas, ganti ayam jadi sapi...',
                      controller: _noteCtrl,
                      multiline: true,
                      onChanged: notifier.onChangedNote,
                    ),
                  ],
                ),
        ),
        if (!isEmpty)
          StepFooter(
            label: [
              '$count item',
              if (totalWeight > 0) totalWeight.toKilogram(),
            ].join(' · '),
            amount: subtotal.formatNumberToCurrency(),
            button: 'Lanjutkan',
            onNext: widget.onNext,
          ),
      ],
    );
  }
}
