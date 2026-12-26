import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/basket_bar.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/consumer_product_detail_screen.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/step_frame.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Food and laundry flows — Step 0. The shops that sell something of [type], best rated
/// first.
/// Food opens with a row of recommended dishes above the shops; its chips are the
/// kinds of food on sale, and a chip turns the row into a grid of matches. A search lists the
/// dishes it finds under the shop that sells them, and the shops it finds as cards.
/// Tapping a shop selects it and advances to its menu or services. Tapping a dish opens it
/// and comes back here, where a bar sums up the basket. Data is repo-backed via
/// [foodProvider].
class StepMerchantList extends ConsumerStatefulWidget {
  const StepMerchantList({
    super.key,
    required this.type,
    required this.title,
    required this.onSelect,
    this.onOpenBasket,
  });

  final ProductType type;
  final String title;

  final void Function(Partner merchant) onSelect;

  /// Null where the flow has no basket to review.
  final VoidCallback? onOpenBasket;

  @override
  ConsumerState<StepMerchantList> createState() => _StepMerchantListState();
}

class _StepMerchantListState extends ConsumerState<StepMerchantList>
    with AutomaticKeepAliveClientMixin {
  final _searchController = TextEditingController();
  String _query = '';
  String? _category;

  /// Back from a shop, the search is still there.
  @override
  bool get wantKeepAlive => true;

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

  void _openFood(Product food) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ConsumerProductDetailScreen(product: food),
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
    final searching = _isFood && _query.trim().isNotEmpty;
    final foundMenus = <String, List<Product>>{};
    for (final food in foundFoods) {
      (foundMenus[food.partnerId] ??= []).add(food);
    }
    final foundShops = shops
        .where((s) => _matches(s.name) && _inCategory(categoriesOf(s)))
        .toList();

    // What each shop sells, as names under its own.
    final menuOf = <String, List<String>>{};
    for (final p in _isFood ? foods : data.products) {
      if (p.type == widget.type) (menuOf[p.partnerId] ??= []).add(p.name);
    }

    Widget foodCard(Product food) => DishCard(
      food: food,
      shopName: shopOf[food.partnerId]!.name,
      onTap: () => _openFood(food),
    );

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 8.h),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Kembali',
                child: const MCircleBack(),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: MSearch(
                  controller: _searchController,
                  placeholder: _isFood
                      ? 'Cari makanan atau warung...'
                      : 'Cari merchant...',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              if (!filtering)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 4.h),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      widget.title,
                      style: BaseTypography.displayLg.copyWith(
                        fontSize: 34.sp,
                        height: 1.1,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                ),
              if (categories.isNotEmpty)
                PinnedHeaderSliver(child: _chips(categories)),
              if (foundFoods.isEmpty && foundShops.isEmpty)
                SliverToBoxAdapter(
                  child: MEmptyState(
                    icon: Icons.storefront_outlined,
                    title: _isFood
                        ? 'Belum ada makanan atau warung'
                        : 'Belum ada merchant',
                    subtitle: filtering
                        ? 'Coba kategori atau kata kunci lain.'
                        : 'Cek lagi nanti, ya.',
                  ),
                ),
              if (foundFoods.isNotEmpty) ...[
                _SectionTitle(
                  searching
                      ? 'Menu'
                      : filtering
                      ? 'Makanan'
                      : 'Rekomendasi makanan',
                ),
                if (searching)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    sliver: SliverList.separated(
                      itemCount: foundMenus.length,
                      separatorBuilder: (_, _) => SizedBox(height: 10.h),
                      itemBuilder: (_, i) {
                        final MapEntry(key: id, value: products) = foundMenus
                            .entries
                            .elementAt(i);
                        return FoundMenu(
                          shop: shopOf[id]!,
                          products: products,
                          onShop: () => widget.onSelect(shopOf[id]!),
                          onProduct: _openFood,
                        );
                      },
                    ),
                  )
                else if (filtering)
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 16.h,
                        crossAxisSpacing: 12.w,
                        mainAxisExtent: 184.h,
                      ),
                      itemCount: foundFoods.length,
                      itemBuilder: (_, i) => foodCard(foundFoods[i]),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 172.h,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        itemCount: min(foundFoods.length, 10),
                        separatorBuilder: (_, _) => SizedBox(width: 12.w),
                        // Two and a half fit, so the row shows it goes on.
                        itemBuilder: (_, i) => SizedBox(
                          width: 132.w,
                          child: foodCard(foundFoods[i]),
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(child: SizedBox(height: 12.h)),
              ],
              if (foundShops.isNotEmpty) ...[
                if (_isFood)
                  _SectionTitle(filtering ? 'Warung' : 'Rekomendasi warung')
                else
                  SliverToBoxAdapter(child: SizedBox(height: 8.h)),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                  sliver: SliverList.separated(
                    itemCount: foundShops.length,
                    separatorBuilder: (_, _) =>
                        SizedBox(height: searching ? 10.h : 14.h),
                    itemBuilder: (_, i) {
                      final shop = foundShops[i];
                      final menu = menuOf[shop.id] ?? const <String>[];
                      void open() => widget.onSelect(shop);
                      return searching
                          ? FoundShop(shop: shop, menu: menu, onTap: open)
                          : OutletRow(shop: shop, menu: menu, onTap: open);
                    },
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ),
            ],
          ),
        ),
        if (widget.onOpenBasket case final open?) BasketBar(onTap: open),
      ],
    );
  }

  Widget _chips(List<String> categories) => ColoredBox(
    color: BaseColor.canvas,
    child: SizedBox(
      height: 52.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
        itemCount: categories.length + 1,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (_, i) {
          final category = i == 0 ? null : categories[i - 1];
          return MChip(
            label: category ?? 'Semua',
            active: _category == category,
            onTap: () => setState(() => _category = category),
          );
        },
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 10.h),
    sliver: SliverToBoxAdapter(child: StepHeading(label)),
  );
}
