import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

// ── Dummy data ────────────────────────────────────────────────────────────────

class _DummyProduct {
  final String name;
  final String category;
  final String price;
  final bool available;
  final int stock;

  const _DummyProduct({
    required this.name,
    required this.category,
    required this.price,
    required this.available,
    required this.stock,
  });
}

const _dummyProducts = [
  _DummyProduct(
    name: 'Nasi Kuning',
    category: 'Makanan Utama',
    price: 'Rp 18.000',
    available: true,
    stock: 20,
  ),
  _DummyProduct(
    name: 'Nasi Goreng Spesial',
    category: 'Makanan Utama',
    price: 'Rp 22.000',
    available: true,
    stock: 15,
  ),
  _DummyProduct(
    name: 'Ayam Rica-Rica',
    category: 'Lauk',
    price: 'Rp 15.000',
    available: true,
    stock: 30,
  ),
  _DummyProduct(
    name: 'Perkedel Jagung',
    category: 'Lauk',
    price: 'Rp 5.000',
    available: false,
    stock: 0,
  ),
  _DummyProduct(
    name: 'Es Teh Manis',
    category: 'Minuman',
    price: 'Rp 5.000',
    available: true,
    stock: 50,
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Row(
            children: [
              Expanded(
                child: Text('Products', style: BaseTypography.display.toAccent),
              ),
              Container(
                padding: EdgeInsets.all(BaseSize.w8),
                decoration: BoxDecoration(
                  color: BaseColor.accentPill,
                  borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: BaseColor.accent,
                  size: 20,
                ),
              ),
            ],
          ),
          Gap.h16,

          // ── Search bar ────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: BaseSize.w12,
              vertical: BaseSize.h8,
            ),
            decoration: BoxDecoration(
              color: BaseColor.surface,
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              border: Border.all(color: BaseColor.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.search_rounded,
                    color: BaseColor.muted, size: 18),
                Gap.w8,
                Text('Cari produk...', style: BaseTypography.body.toMuted),
              ],
            ),
          ),
          Gap.h16,

          // ── Product list ──────────────────────────────────────────────
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: _dummyProducts.length,
              separatorBuilder: (_, _) => Gap.h12,
              itemBuilder: (_, index) =>
                  _ProductCard(product: _dummyProducts[index]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Product Card ──────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});
  final _DummyProduct product;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(
          color: product.available ? BaseColor.border : BaseColor.danger.withAlpha(80),
        ),
      ),
      child: Row(
        children: [
          // ── Icon placeholder ──────────────────────────────────────────
          Container(
            width: BaseSize.w48,
            height: BaseSize.w48,
            decoration: BoxDecoration(
              color: BaseColor.background,
              borderRadius: BorderRadius.circular(BaseSize.radiusSm),
            ),
            child: Icon(
              Icons.fastfood_rounded,
              color: product.available ? BaseColor.accent : BaseColor.muted,
              size: 24,
            ),
          ),
          Gap.w12,

          // ── Info ──────────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: BaseTypography.bodyMedium.bold),
                Gap.h4,
                Text(product.category, style: BaseTypography.small.toMuted),
                Gap.h4,
                Row(
                  children: [
                    Text(product.price, style: BaseTypography.small.toAccent),
                    Gap.w8,
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: BaseSize.w6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: product.available
                            ? BaseColor.successPill
                            : BaseColor.danger.withAlpha(30),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        product.available
                            ? 'Stok: ${product.stock}'
                            : 'Habis',
                        style: BaseTypography.tab.copyWith(
                          color: product.available
                              ? BaseColor.success
                              : BaseColor.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: BaseColor.muted),
        ],
      ),
    );
  }
}
