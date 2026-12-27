import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Consumer product detail screen — Mapalus Revamp `screens-extras.jsx`.
///
/// Hero photo with floating back button, name + price, optional variants /
/// add-ons placeholder, notes textarea, sticky qty stepper + add-to-cart bar.
class ConsumerProductDetailScreen extends ConsumerStatefulWidget {
  const ConsumerProductDetailScreen({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<ConsumerProductDetailScreen> createState() =>
      _ConsumerProductDetailScreenState();
}

class _ConsumerProductDetailScreenState
    extends ConsumerState<ConsumerProductDetailScreen> {
  int _qty = 1;
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final cart = ref.read(cartProvider);
    final existing = cart.productOrders.cast<ProductOrder?>().firstWhere(
      (po) => po?.product.id == widget.product.id,
      orElse: () => null,
    );
    if (existing != null) {
      _qty = existing.quantity.toInt().clamp(1, widget.product.stock ?? 99);
    }
    // The order has one note, so this edits the same one as the Keranjang.
    if (cart.isFor(widget.product.partnerId)) _notesCtrl.text = cart.note;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  /// Less than one: takes it out of the basket, if it is there.
  void _removeAndClose() {
    ref
        .read(cartProvider.notifier)
        .addOrUpdateProduct(ProductOrder(product: widget.product));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final total = p.price * _qty;

    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  color: context.colors.surfaceAlt,
                  child: p.image.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: p.image,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              size: 40,
                              color: context.colors.inkLo,
                            ),
                          ),
                        )
                      : Center(
                          child: Icon(
                            Icons.restaurant_rounded,
                            size: 40,
                            color: context.colors.inkLo,
                          ),
                        ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: context.text.h2),
                    SizedBox(height: 6.h),
                    Wrap(
                      spacing: 12.w,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          p.price.formatNumberToCurrency(),
                          style: context.text.h2.tabular.copyWith(
                            color: context.colors.brandInk,
                          ),
                        ),
                        MRating(p.rating),
                      ],
                    ),
                    if (p.description.isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      Text(
                        p.description,
                        style: context.text.body.copyWith(
                          color: context.colors.ink,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(height: 1, color: context.colors.border),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 12.h),
                child: Text(
                  'Catatan untuk penjual',
                  style: context.text.bodyStrong,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                child: MField(
                  placeholder: 'Berlaku untuk seluruh pesanan (opsional)',
                  controller: _notesCtrl,
                  multiline: true,
                ),
              ),
              SizedBox(height: 120.h),
            ],
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16.w,
            child: const MCircleBack(),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
              decoration: BoxDecoration(
                color: context.colors.canvas,
                border: Border(top: BorderSide(color: context.colors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    _StepperPill(
                      qty: _qty,
                      onAdd: p.hasStockFor(_qty + 1)
                          ? () => setState(() => _qty++)
                          : null,
                      onSub: _qty > 1
                          ? () => setState(() => _qty--)
                          : _removeAndClose,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: MButton(
                        full: true,
                        size: MButtonSize.lg,
                        label: 'Tambah · ${total.formatNumberToCurrency()}',
                        onPressed: () async {
                          if (!await confirmNewBasket(context, ref, p) ||
                              !context.mounted) {
                            return;
                          }
                          ref.read(cartProvider.notifier)
                            ..addOrUpdateProduct(
                              ProductOrder(
                                product: p,
                                quantity: _qty.toDouble(),
                                totalPrice: total,
                              ),
                            )
                            ..onChangedNote(_notesCtrl.text.trim());
                          Navigator.of(context).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperPill extends StatelessWidget {
  const _StepperPill({
    required this.qty,
    required this.onAdd,
    required this.onSub,
  });
  final int qty;
  final VoidCallback? onAdd;
  final VoidCallback onSub;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56.h,
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onSub,
            icon: const Icon(Icons.remove_rounded),
            color: context.colors.inkHi,
          ),
          SizedBox(
            width: 28.w,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: context.text.bodyStrong.copyWith(fontSize: 16.sp),
            ),
          ),
          IconButton(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            color: context.colors.brandInk,
          ),
        ],
      ),
    );
  }
}
