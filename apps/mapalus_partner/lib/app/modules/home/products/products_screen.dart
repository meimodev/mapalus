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
                child: Text(
                  'Produk',
                  style: context.text.displayMd.copyWith(
                    color: context.colors.brandInk,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  context.pushNamed('product-detail');
                },
                child: Container(
                  padding: EdgeInsets.all(BaseSize.w8),
                  decoration: BoxDecoration(
                    color: context.colors.brandSoft,
                    borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    color: context.colors.brandInk,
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
              loading: () => const Center(child: MLoading()),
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
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: context.colors.fieldBorder),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: context.colors.inkLo, size: 18),
          Gap.w8,
          Expanded(
            child: TextField(
              controller: _searchController,
              style: context.text.body,
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                hintStyle: context.text.body.copyWith(
                  color: context.colors.inkLo,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () => setState(_searchController.clear),
              child: Icon(
                Icons.close_rounded,
                color: context.colors.inkLo,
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
            Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: context.colors.inkLo,
            ),
            Gap.h16,
            Text(
              _searchController.text.isNotEmpty
                  ? 'Tidak ada produk yang cocok'
                  : 'Belum ada produk',
              style: context.text.bodyMedium.copyWith(
                color: context.colors.inkLo,
              ),
            ),
            if (_searchController.text.isEmpty) ...[
              Gap.h8,
              Text(
                'Tekan + untuk menambahkan produk',
                style: context.text.small.copyWith(color: context.colors.inkLo),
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
          Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: context.colors.danger,
          ),
          Gap.h16,
          Text(
            'Gagal memuat produk',
            style: context.text.bodyMedium.copyWith(
              color: context.colors.danger,
            ),
          ),
          Gap.h8,
          Text(
            AppException.messageOf(error),
            style: context.text.small.copyWith(color: context.colors.inkLo),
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
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(
            color: isAvailable
                ? context.colors.border
                : context.colors.danger.withAlpha(80),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: BaseSize.w48,
              height: BaseSize.w48,
              decoration: BoxDecoration(
                color: context.colors.canvas,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
              clipBehavior: Clip.hardEdge,
              child: hasImage
                  ? CustomImage(imageUrl: product.image)
                  : Icon(
                      _typeIcon(),
                      color: isAvailable
                          ? context.colors.brandInk
                          : context.colors.inkLo,
                      size: 24,
                    ),
            ),
            Gap.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: context.text.bodyMedium.w600),
                  Gap.h4,
                  Text(
                    product.category,
                    style: context.text.small.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                  Gap.h4,
                  Wrap(
                    spacing: BaseSize.w8,
                    runSpacing: 4,
                    children: [
                      Text(
                        formattedPrice,
                        style: context.text.small
                            .copyWith(color: context.colors.brandInk)
                            .tabular,
                      ),
                      MRating(product.rating),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: BaseSize.w6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isAvailable
                              ? context.colors.successSoft
                              : context.colors.danger.withAlpha(30),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          !isAvailable
                              ? 'Habis'
                              : product.stock == null
                              ? 'Tersedia'
                              : 'Stok: ${product.stock}',
                          style: context.text.tab.copyWith(
                            color: isAvailable
                                ? context.colors.success
                                : context.colors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.colors.inkLo),
          ],
        ),
      ),
    );
  }
}
