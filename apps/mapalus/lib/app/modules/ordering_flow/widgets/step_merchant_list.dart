import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/consumer_product_detail_screen.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Food and laundry flows — Step 0. Merchant list per `design/screens-food.jsx`
/// ScrFoodList, showing the shops that sell something of [type], best rated first.
/// Food opens with a row of recommended dishes above the shops; its chips are the
/// kinds of food on sale, and a search or a chip turns the row into a grid of matches.
/// Tapping a shop selects it and advances to its menu or services; tapping a dish does
/// the same and opens the dish on top. Data is repo-backed via [foodProvider].
class StepMerchantList extends ConsumerStatefulWidget {
  const StepMerchantList({
    super.key,
    required this.type,
    required this.title,
    required this.onSelect,
  });

  final ProductType type;
  final String title;

  final void Function(Partner merchant) onSelect;

  @override
  ConsumerState<StepMerchantList> createState() => _StepMerchantListState();
}

class _StepMerchantListState extends ConsumerState<StepMerchantList> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isFood => widget.type == ProductType.food;

  bool _matches(String name) =>
      name.toLowerCase().contains(_query.trim().toLowerCase());

  bool _inCategory(Iterable<String> categories) =>
      _category == null || categories.contains(_category);

  void _openFood(Product food, Partner shop) {
    widget.onSelect(shop);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConsumerProductDetailScreen(product: food),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foodAsync = ref.watch(foodProvider);

    if (foodAsync.isLoading) {
      return const LoadingWrapper(loading: true, child: SizedBox.shrink());
    }
    if (foodAsync.hasError) {
      return Padding(
        padding: EdgeInsets.all(24.w),
        child: MEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat merchant',
          subtitle: AppException.messageOf(foodAsync.error!),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(foodProvider),
        ),
      );
    }

    final data = foodAsync.value ?? const FoodState();
    final shops = data.shopsFor(widget.type);
    final shopOf = {for (final shop in shops) shop.id: shop};
    final foods = _isFood ? data.foods : const <Product>[];

    // Food is searched by what is on the menu, laundry by the kind of shop.
    Set<String> categoriesOf(Partner shop) => _isFood
        ? {
            for (final food in foods)
              if (food.partnerId == shop.id) food.category,
          }
        : {shop.category};
    final categories = {
      for (final shop in shops) ...categoriesOf(shop),
    }.where((c) => c.isNotEmpty).toList()..sort();

    final filtering = _query.trim().isNotEmpty || _category != null;
    final foundFoods = foods
        .where((f) => _matches(f.name) && _inCategory([f.category]))
        .toList();
    final foundShops = shops
        .where((s) => _matches(s.name) && _inCategory(categoriesOf(s)))
        .toList();

    Widget foodCard(Product food) => _FoodCard(
      food: food,
      shopName: shopOf[food.partnerId]!.name,
      onTap: () => _openFood(food, shopOf[food.partnerId]!),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MAppBar(title: widget.title),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 0),
          child: MSearch(
            controller: _searchController,
            placeholder: _isFood
                ? 'Cari makanan atau warung...'
                : 'Cari merchant...',
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SizedBox(height: 12.h),
        if (categories.isNotEmpty) ...[
          SizedBox(
            height: 36.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              itemCount: categories.length + 1,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return MChip(
                    label: 'Semua',
                    active: _category == null,
                    onTap: () => setState(() => _category = null),
                  );
                }
                final c = categories[i - 1];
                return MChip(
                  label: c,
                  active: _category == c,
                  onTap: () => setState(() => _category = c),
                );
              },
            ),
          ),
          SizedBox(height: 12.h),
        ],
        Expanded(
          child: foundFoods.isEmpty && foundShops.isEmpty
              ? Align(
                  alignment: Alignment.topCenter,
                  child: MEmptyState(
                    icon: Icons.storefront_outlined,
                    title: _isFood
                        ? 'Belum ada makanan atau warung'
                        : 'Belum ada merchant',
                    subtitle: filtering
                        ? 'Coba kategori atau kata kunci lain.'
                        : 'Cek lagi nanti, ya.',
                  ),
                )
              : CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    if (foundFoods.isNotEmpty) ...[
                      _SectionTitle(
                        filtering ? 'Makanan' : 'Rekomendasi makanan',
                      ),
                      if (filtering)
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          sliver: SliverGrid.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12.h,
                                  crossAxisSpacing: 12.w,
                                  mainAxisExtent: _FoodCard.height,
                                ),
                            itemCount: foundFoods.length,
                            itemBuilder: (_, i) => foodCard(foundFoods[i]),
                          ),
                        )
                      else
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: _FoodCard.height,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              itemCount: min(foundFoods.length, 10),
                              separatorBuilder: (_, _) => SizedBox(width: 12.w),
                              // Narrow enough to leave the edge of a third card showing.
                              itemBuilder: (_, i) => SizedBox(
                                width: 144.w,
                                child: foodCard(foundFoods[i]),
                              ),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(child: SizedBox(height: 24.h)),
                    ],
                    if (foundShops.isNotEmpty) ...[
                      if (_isFood)
                        _SectionTitle(
                          filtering ? 'Warung' : 'Rekomendasi warung',
                        ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
                        sliver: SliverList.separated(
                          itemCount: foundShops.length,
                          separatorBuilder: (_, _) => SizedBox(height: 12.h),
                          itemBuilder: (_, i) => _MerchantCard(
                            merchant: foundShops[i],
                            onTap: () => widget.onSelect(foundShops[i]),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 12.h),
    sliver: SliverToBoxAdapter(
      child: Text(
        label,
        style: BaseTypography.h3.copyWith(color: BaseColor.inkHi),
      ),
    ),
  );
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({
    required this.food,
    required this.shopName,
    required this.onTap,
  });

  static double get height => 208.h;

  final Product food;
  final String shopName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
              child: _Photo(food.image, Icons.restaurant_rounded),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.inkHi,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2.h),
                Text(
                  shopName,
                  style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 6.h),
                Text(
                  food.price.formatNumberToCurrency(),
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.brand,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantCard extends StatelessWidget {
  const _MerchantCard({required this.merchant, required this.onTap});

  final Partner merchant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
            child: AspectRatio(
              aspectRatio: 2.4,
              child: _Photo(merchant.image, Icons.storefront_outlined),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  merchant.name,
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.inkHi,
                    fontSize: 15.sp,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (merchant.category.isNotEmpty) ...[
                  SizedBox(height: 4.h),
                  Text(
                    merchant.category,
                    style: BaseTypography.small.copyWith(
                      color: BaseColor.inkLo,
                    ),
                  ),
                ],
                SizedBox(height: 8.h),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: BaseColor.brand,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      merchant.rating > 0
                          ? merchant.rating.toStringAsFixed(1)
                          : 'Baru',
                      style: BaseTypography.small.copyWith(
                        color: BaseColor.ink,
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

class _Photo extends StatelessWidget {
  const _Photo(this.url, this.icon);

  final String url;

  /// Shown while there is no photo.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Icon(icon, size: 28, color: BaseColor.inkLo),
    );
    return ColoredBox(
      color: BaseColor.surfaceAlt,
      child: url.isEmpty
          ? fallback
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
    );
  }
}
