import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'products_controller.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncProducts = ref.watch(productsProvider);

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Row(
            children: [
              Expanded(
                child: Text('Produk', style: BaseTypography.display.toAccent),
              ),
              GestureDetector(
                onTap: () {
                  context.pushNamed('product-detail');
                },
                child: Container(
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
              ),
            ],
          ),
          Gap.h16,
          _buildSearchBar(),
          Gap.h16,
          Expanded(
            child: asyncProducts.when(
              skipError: true, // keep what we have while it retries
              data: _buildProductList,
              error: (error, _) => _buildError(error),
              loading: () => const Center(
                child: CircularProgressIndicator(color: BaseColor.accent),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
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
          const Icon(Icons.search_rounded, color: BaseColor.muted, size: 18),
          Gap.w8,
          Expanded(
            child: TextField(
              controller: _searchController,
              style: BaseTypography.body,
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                hintStyle: BaseTypography.body.toMuted,
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () => setState(_searchController.clear),
              child: const Icon(
                Icons.close_rounded,
                color: BaseColor.muted,
                size: 18,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProductList(List<Product> all) {
    final search = _searchController.text.toLowerCase();
    final products = all
        .where((p) => p.name.toLowerCase().contains(search))
        .toList();
    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: BaseColor.muted,
            ),
            Gap.h16,
            Text(
              _searchController.text.isNotEmpty
                  ? 'Tidak ada produk yang cocok'
                  : 'Belum ada produk',
              style: BaseTypography.bodyMedium.toMuted,
            ),
            if (_searchController.text.isEmpty) ...[
              Gap.h8,
              Text(
                'Tekan + untuk menambahkan produk',
                style: BaseTypography.small.toMuted,
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: products.length,
      separatorBuilder: (_, _) => Gap.h12,
      itemBuilder: (_, index) => _ProductCard(product: products[index]),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: BaseColor.danger,
          ),
          Gap.h16,
          Text(
            'Gagal memuat produk',
            style: BaseTypography.bodyMedium.copyWith(color: BaseColor.danger),
          ),
          Gap.h8,
          Text(
            AppException.messageOf(error),
            style: BaseTypography.small.toMuted,
            textAlign: TextAlign.center,
          ),
          Gap.h16,
          ButtonWidget(
            text: 'Coba Lagi',
            onPressed: () => ref.invalidate(productsProvider),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});
  final Product product;

  IconData _typeIcon() {
    switch (product.type) {
      case ProductType.grocery:
        return Icons.shopping_basket_rounded;
      case ProductType.laundry:
        return Icons.local_laundry_service_rounded;
      case ProductType.food:
      default:
        return Icons.fastfood_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAvailable = product.canBeOrdered;
    final formattedPrice = 'Rp ${product.price.toFormatThousand}';
    final hasImage = product.image.contains('http');

    return GestureDetector(
      onTap: () {
        context.pushNamed('product-detail', extra: product.id);
      },
      child: Container(
        padding: EdgeInsets.all(BaseSize.w12),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(
            color: isAvailable
                ? BaseColor.border
                : BaseColor.danger.withAlpha(80),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: BaseSize.w48,
              height: BaseSize.w48,
              decoration: BoxDecoration(
                color: BaseColor.background,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
              clipBehavior: Clip.hardEdge,
              child: hasImage
                  ? CustomImage(imageUrl: product.image)
                  : Icon(
                      _typeIcon(),
                      color: isAvailable ? BaseColor.accent : BaseColor.muted,
                      size: 24,
                    ),
            ),
            Gap.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: BaseTypography.bodyMedium.bold),
                  Gap.h4,
                  Text(product.category, style: BaseTypography.small.toMuted),
                  Gap.h4,
                  Wrap(
                    spacing: BaseSize.w8,
                    runSpacing: 4,
                    children: [
                      Text(
                        formattedPrice,
                        style: BaseTypography.small.toAccent,
                      ),
                      MRating(product.rating),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: BaseSize.w6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isAvailable
                              ? BaseColor.successPill
                              : BaseColor.danger.withAlpha(30),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          !isAvailable
                              ? 'Habis'
                              : product.stock == null
                              ? 'Tersedia'
                              : 'Stok: ${product.stock}',
                          style: BaseTypography.tab.copyWith(
                            color: isAvailable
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
      ),
    );
  }
}
