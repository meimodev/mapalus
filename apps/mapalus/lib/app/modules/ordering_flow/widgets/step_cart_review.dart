import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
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
            style: BaseTypography.small.copyWith(color: BaseColor.surface),
          ),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Urungkan',
            textColor: BaseColor.brand,
            onPressed: () => notifier.insertProductAt(
              po,
              index,
              restoreVoucher: clearedVoucher,
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final items = cartState.productOrders;
    final isEmpty = items.isEmpty;

    // Voucher is a Summary-step concern; the cart shows a plain subtotal.
    final subtotal = cartState.productPrice;
    final totalWeight = cartState.productWeight;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(8.w, 4.h, 16.w, 0),
          child: Row(
            children: [
              MCircleBack(onTap: widget.onBack),
              SizedBox(width: 12.w),
              Text('Keranjang', style: BaseTypography.h2),
              const Spacer(),
              Text('${items.length} produk', style: BaseTypography.caption),
            ],
          ),
        ),
        SizedBox(height: 12.h),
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
                      _CartItem(
                        productOrder: po,
                        onIncrement: !po.product.hasStockFor(po.quantity + 1)
                            ? null
                            : () => notifier.onChangedQuantity(
                                po.copyWith(
                                  quantity: po.quantity + 1,
                                  totalPrice: lineTotal(
                                    po.quantity + 1,
                                    po.product.price,
                                  ),
                                ),
                              ),
                        onDecrement: () => notifier.onChangedQuantity(
                          po.copyWith(
                            quantity: po.quantity - 1,
                            totalPrice: lineTotal(
                              po.quantity - 1,
                              po.product.price,
                            ),
                          ),
                        ),
                        onRemove: () => _removeItem(po, index),
                      ),
                      SizedBox(height: 8.h),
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
          Container(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 12.h),
            decoration: const BoxDecoration(
              color: BaseColor.surface,
              border: Border(top: BorderSide(color: BaseColor.border)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${items.length} produk · ${totalWeight > 0 ? totalWeight.toKilogram() : '-'}',
                          style: BaseTypography.caption,
                        ),
                      ),
                      Text(
                        subtotal.formatNumberToCurrency(),
                        style: BaseTypography.h3.copyWith(
                          color: BaseColor.brand,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  MButton(
                    full: true,
                    size: MButtonSize.lg,
                    label: 'Lanjutkan',
                    onPressed: widget.onNext,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CartItem extends StatelessWidget {
  const _CartItem({
    required this.productOrder,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final ProductOrder productOrder;
  final VoidCallback? onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final subtotal = lineTotal(
      productOrder.quantity,
      productOrder.product.price,
    );

    return MCard(
      padding: EdgeInsets.all(10.w),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: SizedBox(
              width: 56.w,
              height: 56.w,
              child: productOrder.product.image.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: productOrder.product.image,
                      fit: BoxFit.cover,
                      placeholder: (_, _) =>
                          Container(color: BaseColor.surfaceAlt),
                      errorWidget: (_, _, _) => Container(
                        color: BaseColor.surfaceAlt,
                        child: const Icon(
                          Icons.image_outlined,
                          size: 16,
                          color: BaseColor.inkLo,
                        ),
                      ),
                    )
                  : Container(
                      color: BaseColor.surfaceAlt,
                      child: const Icon(
                        Icons.image_outlined,
                        size: 16,
                        color: BaseColor.inkLo,
                      ),
                    ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        productOrder.product.name,
                        style: BaseTypography.bodyMedium.copyWith(
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: onRemove,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.only(left: 8.w, bottom: 4.h),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 18.sp,
                          color: BaseColor.inkLo,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  '${productOrder.product.price.formatNumberToCurrency()} / '
                  '${productOrder.product.unit?.translate ?? 'item'}',
                  style: BaseTypography.caption,
                ),
                SizedBox(height: 8.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MQtyStepper(
                      qty: productOrder.quantity.toInt(),
                      minQty: 1,
                      onAdd: onIncrement,
                      onSub: onDecrement,
                    ),
                    Text(
                      subtotal.formatNumberToCurrency(),
                      style: BaseTypography.bodyStrong.copyWith(
                        color: BaseColor.inkHi,
                        fontSize: 14.sp,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
