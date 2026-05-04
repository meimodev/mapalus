import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class StepCartReview extends ConsumerWidget {
  const StepCartReview({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);

    final items = cartState.productOrders;
    final isEmpty = items.isEmpty;
    final totalPrice = items.fold<double>(
      0,
      (total, po) => total + (po.quantity * po.product.price),
    );
    final totalWeight = items.fold<double>(
      0,
      (total, po) => total + (po.quantity * po.product.weight),
    );

    return Column(
      children: [
        // ── Header ───────────────────────────────────────────────────────
        Padding(
          padding: EdgeInsets.fromLTRB(
            BaseSize.w20,
            BaseSize.h16,
            BaseSize.w20,
            0,
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: onBack,
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: BaseColor.muted,
                  size: 22,
                ),
              ),
              Gap.w12,
              Text(
                'Detail Pesanan',
                style: BaseTypography.heading,
              ),
              const Spacer(),
              Text(
                '${items.length} produk',
                style: BaseTypography.small.toMuted,
              ),
            ],
          ),
        ),

        Gap.h12,

        // ── Cart Items List ──────────────────────────────────────────────
        Expanded(
          child: isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shopping_cart_outlined,
                        size: 48,
                        color: BaseColor.muted,
                      ),
                      Gap.h12,
                      Text(
                        'Keranjang kosong',
                        style: BaseTypography.heading.toMuted,
                      ),
                      Gap.h4,
                      Text(
                        'Tambahkan produk terlebih dahulu',
                        style: BaseTypography.small,
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
                  itemCount: items.length + 1,
                  separatorBuilder: (_, _) => Gap.h8,
                  itemBuilder: (_, index) {
                    if (index == items.length) {
                      return _NoteField(
                        note: cartState.note,
                        onChanged: notifier.onChangedNote,
                      );
                    }
                    return _CartItem(
                      productOrder: items[index],
                      onIncrement: () => notifier.onChangedQuantity(
                        items[index].copyWith(
                          quantity: items[index].quantity + 1,
                          totalPrice: (items[index].quantity + 1) *
                              items[index].product.price,
                        ),
                      ),
                      onDecrement: () {
                        if (items[index].quantity.toInt() <= 1) {
                          notifier.onPressedItemDelete(items[index]);
                        } else {
                          notifier.onChangedQuantity(
                            items[index].copyWith(
                              quantity: items[index].quantity - 1,
                              totalPrice: (items[index].quantity - 1) *
                                  items[index].product.price,
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),

        // ── Bottom Bar ───────────────────────────────────────────────────
        if (!isEmpty)
          Container(
            padding: EdgeInsets.fromLTRB(
              BaseSize.w20,
              BaseSize.h12,
              BaseSize.w20,
              BaseSize.h12 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: BaseColor.surface,
              border: Border(
                top: BorderSide(color: BaseColor.border, width: 1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${items.length} produk · ${totalWeight > 0 ? totalWeight.toKilogram() : '-'}',
                      style: BaseTypography.small.toMuted,
                    ),
                    Text(
                      totalPrice.formatNumberToCurrency(),
                      style: BaseTypography.bodyMedium.bold.toAccent,
                    ),
                  ],
                ),
                Gap.h12,
                GestureDetector(
                  onTap: onNext,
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
                        'Lanjutkan Pesanan',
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
      ],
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

    return Container(
      padding: EdgeInsets.all(BaseSize.w8),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        children: [
          // ── Product Thumbnail ──────────────────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 48,
              height: 48,
              child: productOrder.product.image.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: productOrder.product.image,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(
                        color: BaseColor.background,
                        child: const Icon(
                          Icons.image_outlined,
                          size: 16,
                          color: BaseColor.muted,
                        ),
                      ),
                      errorWidget: (_, _, _) => Container(
                        color: BaseColor.background,
                        child: const Icon(
                          Icons.image_outlined,
                          size: 16,
                          color: BaseColor.muted,
                        ),
                      ),
                    )
                  : Container(
                      color: BaseColor.background,
                      child: const Icon(
                        Icons.image_outlined,
                        size: 16,
                        color: BaseColor.muted,
                      ),
                    ),
            ),
          ),

          Gap.w8,

          // ── Product Info + Stepper ─────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productOrder.product.name,
                  style: BaseTypography.small.w500,
                ),
                if (productOrder.product.unit != null)
                  Text(
                    'per ${productOrder.product.unit!.translate}',
                    style: BaseTypography.tab.toMuted,
                  ),
                Gap.h4,
                Text(
                  '${productOrder.product.price.formatNumberToCurrency()} / ${productOrder.product.unit?.translate ?? 'item'}',
                  style: BaseTypography.small.toMuted,
                ),
                Gap.h4,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CartStepper(
                      quantity: productOrder.quantity.toInt(),
                      onDecrement: onDecrement,
                      onIncrement: onIncrement,
                    ),
                    Text(
                      subtotal.formatNumberToCurrency(),
                      style: BaseTypography.small.bold.toAccent,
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

class _CartStepper extends StatelessWidget {
  const _CartStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onDecrement,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: BaseColor.accentSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              quantity <= 1
                  ? Icons.delete_outline_rounded
                  : Icons.remove_rounded,
              size: 14,
              color: quantity <= 1 ? BaseColor.danger : BaseColor.accent,
            ),
          ),
        ),
        Gap.w8,
        Text(
          '$quantity',
          style: BaseTypography.small.bold,
        ),
        Gap.w8,
        GestureDetector(
          onTap: onIncrement,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: BaseColor.accentSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.add_rounded,
              size: 14,
              color: BaseColor.accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({required this.note, required this.onChanged});

  final String note;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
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
              const Icon(
                Icons.notes_rounded,
                size: 14,
                color: BaseColor.muted,
              ),
              Gap.w8,
              Text(
                'Catatan untuk penjual (opsional)',
                style: BaseTypography.small.toMuted,
              ),
            ],
          ),
          Gap.h8,
          TextField(
            controller: TextEditingController(text: note),
            style: BaseTypography.small,
            cursorColor: BaseColor.accent,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Contoh: tidak pedas, ganti ayam jadi sapi...',
              hintStyle: BaseTypography.small.toMuted,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: BaseColor.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: BaseColor.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: BaseColor.accent),
              ),
              contentPadding: EdgeInsets.all(BaseSize.w8),
              isDense: true,
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
