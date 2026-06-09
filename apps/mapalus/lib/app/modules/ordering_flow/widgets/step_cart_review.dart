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

  Future<void> _openVoucherSheet() async {
    final ctrl = TextEditingController();
    await showMSheet<void>(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          0,
          20.w,
          MediaQuery.of(sheetCtx).viewInsets.bottom + 24.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSheetHeader(title: 'Pakai voucher'),
            MField(
              label: 'Kode voucher',
              placeholder: 'Misal: HEMAT10',
              controller: ctrl,
              autofocus: true,
            ),
            SizedBox(height: 16.h),
            MButton(
              full: true,
              size: MButtonSize.lg,
              label: 'Pasang voucher',
              onPressed: () async {
                final code = ctrl.text.trim();
                if (code.isEmpty) return;
                final error = await ref
                    .read(cartProvider.notifier)
                    .applyVoucherCode(code);
                if (!sheetCtx.mounted) return;
                if (error != null) {
                  ScaffoldMessenger.of(sheetCtx).showSnackBar(
                    SnackBar(
                      content: Text(error, style: BaseTypography.small),
                      backgroundColor: BaseColor.danger,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                Navigator.of(sheetCtx).pop();
              },
            ),
          ],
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
    final voucherCode = cartState.voucher?.code;
    final voucherDiscount = cartState.voucherDiscount;

    final subtotal = items.fold<double>(
      0,
      (total, po) => total + (po.quantity * po.product.price),
    );
    final total = (subtotal - voucherDiscount).clamp(0, double.infinity);
    final totalWeight = items.fold<double>(
      0,
      (total, po) => total + (po.quantity * po.product.weight),
    );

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
                    for (final po in items) ...[
                      _CartItem(
                        productOrder: po,
                        onIncrement: () => notifier.onChangedQuantity(
                          po.copyWith(
                            quantity: po.quantity + 1,
                            totalPrice: (po.quantity + 1) * po.product.price,
                          ),
                        ),
                        onDecrement: () {
                          if (po.quantity.toInt() <= 1) {
                            notifier.onPressedItemDelete(po);
                          } else {
                            notifier.onChangedQuantity(
                              po.copyWith(
                                quantity: po.quantity - 1,
                                totalPrice:
                                    (po.quantity - 1) * po.product.price,
                              ),
                            );
                          }
                        },
                      ),
                      SizedBox(height: 8.h),
                    ],
                    SizedBox(height: 4.h),
                    _VoucherRow(
                      code: voucherCode,
                      onAdd: _openVoucherSheet,
                      onRemove: () =>
                          ref.read(cartProvider.notifier).removeVoucher(),
                    ),
                    SizedBox(height: 16.h),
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
                      if (voucherDiscount > 0) ...[
                        Text(
                          '-${voucherDiscount.formatNumberToCurrency()}',
                          style: BaseTypography.bodyStrong.copyWith(
                            color: BaseColor.brand,
                          ),
                        ),
                        SizedBox(width: 8.w),
                      ],
                      Text(
                        total.toDouble().formatNumberToCurrency(),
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

class _VoucherRow extends StatelessWidget {
  const _VoucherRow({
    required this.code,
    required this.onAdd,
    required this.onRemove,
  });

  final String? code;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (code == null) {
      return MCard(
        onTap: onAdd,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        child: Row(
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 18.sp,
              color: BaseColor.brand,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                'Tambah kode voucher',
                style: BaseTypography.bodyStrong.copyWith(
                  color: BaseColor.inkHi,
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_rounded,
              size: 16.sp,
              color: BaseColor.inkLo,
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: BaseColor.brandSoft,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: BaseColor.brand.withValues(alpha: 0.6),
          style: BorderStyle.solid,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.local_offer_rounded, size: 16.sp, color: BaseColor.brand),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Voucher dipakai',
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.brand,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  code!,
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.brand,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              child: Text(
                'Lepas',
                style: BaseTypography.bodyStrong.copyWith(
                  color: BaseColor.brand,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItem extends StatelessWidget {
  const _CartItem({
    required this.productOrder,
    required this.onIncrement,
    required this.onDecrement,
  });

  final ProductOrder productOrder;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final subtotal = productOrder.quantity * productOrder.product.price;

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
                Text(
                  productOrder.product.name,
                  style: BaseTypography.bodyMedium.copyWith(fontSize: 13.sp),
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
