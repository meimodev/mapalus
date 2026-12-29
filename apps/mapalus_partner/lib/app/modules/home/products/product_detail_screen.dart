import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

import 'product_detail_controller.dart';
import 'product_detail_state.dart';
import 'product_form.dart';
import 'product_stock_sheet.dart';
import 'products_screen.dart';

/// One of the shop's products, or the form to change it. Without [productId], the form to add one.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, this.productId});
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(
    productDetailProvider(productId),
  )) {
    AsyncData(:final value) when value.mode == ProductDetailMode.view =>
      _ProductView(productId: productId, product: value.product),
    AsyncData(:final value) => ProductForm(productId: productId, state: value),
    AsyncError(:final error) => Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Produk'),
      body: Center(
        child: MEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat produk',
          subtitle: AppException.messageOf(error),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(productDetailProvider(productId)),
        ),
      ),
    ),
    _ => Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(),
      body: const Center(child: MLoading()),
    ),
  };
}

/// The one main action of a screen, always in reach below what scrolls.
class ProductActionBar extends StatelessWidget {
  const ProductActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.canvas,
      border: Border(top: BorderSide(color: context.colors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
        child: child,
      ),
    ),
  );
}

/// The product as customers see it, and what only the shop needs: whether it is on sale and the stock.
class _ProductView extends ConsumerWidget {
  const _ProductView({required this.productId, required this.product});

  final String? productId;
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void edit() => ref
        .read(productDetailProvider(productId).notifier)
        .setMode(ProductDetailMode.edit);
    final hasPhoto = product.image.contains('http');
    return Scaffold(
      backgroundColor: context.colors.canvas,
      // Messages show above it.
      bottomNavigationBar: ProductActionBar(
        child: MButton(
          label: 'Ubah produk',
          size: MButtonSize.lg,
          full: true,
          onPressed: edit,
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.zero,
            children: [
              if (hasPhoto)
                AspectRatio(
                  aspectRatio: photoRatio,
                  child: CustomImage(imageUrl: product.image),
                )
              else
                _NoPhoto(type: product.type, onAdd: edit),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 32.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(product.name, style: context.text.displayMd),
                    SizedBox(height: 4.h),
                    Text(
                      product.category.isEmpty
                          ? product.type?.translate ?? ''
                          : product.category,
                      style: context.text.body.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Wrap(
                      spacing: 12.w,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: 'Rp ${product.price.toFormatThousand}',
                            children: [
                              if (product.unit case final unit?)
                                TextSpan(
                                  text: ' / ${unit.translate.toLowerCase()}',
                                  style: context.text.body.copyWith(
                                    color: context.colors.inkLo,
                                  ),
                                ),
                            ],
                          ),
                          style: context.text.h2.tabular,
                        ),
                        MRating(product.rating),
                      ],
                    ),
                    if (product.description.isNotEmpty) ...[
                      SizedBox(height: 16.h),
                      Text(product.description, style: context.text.bodyLg),
                    ],
                    SizedBox(height: 24.h),
                    _SaleCard(productId: productId, product: product),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 16.w,
            child: Semantics(
              button: true,
              label: 'Kembali',
              child: const MCircleBack(),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoPhoto extends StatelessWidget {
  const _NoPhoto({required this.type, required this.onAdd});

  final ProductType? type;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Container(
    color: context.colors.surfaceAlt,
    padding: EdgeInsets.fromLTRB(
      20.w,
      MediaQuery.paddingOf(context).top + 40.h,
      20.w,
      24.h,
    ),
    child: Column(
      children: [
        Icon(productIcon(type), size: 56.sp, color: context.colors.inkLo),
        SizedBox(height: 16.h),
        MButton(
          label: 'Tambah foto',
          size: MButtonSize.sm,
          variant: MButtonVariant.secondary,
          leading: Icon(Icons.add_a_photo_outlined, size: 16.sp),
          onPressed: onAdd,
        ),
      ],
    ),
  );
}

/// Takes the product off sale and back with one tap, as that happens in the middle of a busy day.
class _SaleCard extends ConsumerStatefulWidget {
  const _SaleCard({required this.productId, required this.product});

  final String? productId;
  final Product product;

  @override
  ConsumerState<_SaleCard> createState() => _SaleCardState();
}

class _SaleCardState extends ConsumerState<_SaleCard> {
  bool _busy = false;

  Future<void> _setAvailable(bool value) async {
    setState(() => _busy = true);
    await tryOrTell(
      context,
      () => ref
          .read(productDetailProvider(widget.productId).notifier)
          .setAvailable(value),
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _changeStock() async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showMSheet<bool>(
      context: context,
      builder: (_) => ProductStockSheet(productId: widget.productId),
    );
    if (saved != true) return;
    messenger.showSnackBar(const SnackBar(content: Text('Stok disimpan.')));
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final onSale = product.status?.isAvailable ?? false;
    final soldOut = product.stock == 0;
    return MCard(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Or the card's color hides the tile's ripple.
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Bisa dipesan', style: context.text.bodyStrong),
              subtitle: Text(
                !onSale
                    ? 'Pelanggan tidak bisa memesan sampai kamu nyalakan lagi.'
                    : soldOut
                    ? 'Stok habis. Pelanggan bisa memesan lagi setelah stok ditambah.'
                    : 'Matikan kalau sedang tidak dijual.',
                style: context.text.small.copyWith(
                  color: onSale && soldOut
                      ? context.colors.danger
                      : context.colors.inkLo,
                ),
              ),
              value: onSale,
              onChanged: _busy ? null : _setAvailable,
            ),
          ),
          if (product.stock case final stock?) ...[
            Divider(height: 17.h, color: context.colors.border),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: _Fact(label: 'Stok', value: stock.toFormatThousand),
                  ),
                  // By itself, or a screen reader joins it with the text around.
                  Semantics(
                    container: true,
                    button: true,
                    child: MButton(
                      label: 'Ubah stok',
                      size: MButtonSize.sm,
                      variant: MButtonVariant.secondary,
                      onPressed: _changeStock,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!product.isWeightKnown) ...[
            Divider(height: 17.h, color: context.colors.border),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: _Fact(
                label: 'Berat untuk ongkir',
                value: product.weight > 0
                    ? '${product.weight.toFormatThousand} g'
                    : 'Belum diisi',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: context.text.small.copyWith(color: context.colors.inkLo),
      ),
      SizedBox(height: 2.h),
      Text(value, style: context.text.h3.tabular),
    ],
  );
}
