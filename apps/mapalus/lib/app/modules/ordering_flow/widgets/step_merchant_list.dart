import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/basket_bar.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/consumer_product_detail_screen.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_loading.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/step_frame.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/step_order_summary.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Food and laundry flows — Step 0. The shops that sell something of [type], best rated
/// first.
/// Food has where to deliver at the top, then a row of recommended dishes above the shops; its
/// tabs are the kinds of food on sale, and a tab turns the row into a grid of matches. A
/// search looks through every kind, so the tabs slide away until it is cleared. It lists the
/// dishes it finds under the shop that sells them, and the shops it finds as cards.
/// Tapping a shop selects it and advances to its menu or services. Tapping a dish opens it
/// and comes back here, where a bar sums up the basket. Data is repo-backed via
/// [foodProvider]. While it is on its way the top already works, and each section below
/// shows its own loading.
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

  bool get _typed => _query.trim().isNotEmpty;

  /// A tab that is out of sight must not hide results.
  bool _inCategory(Iterable<String> categories) =>
      _typed || _category == null || categories.contains(_category);

  void _openFood(Product food) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ConsumerProductDetailScreen(product: food),
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final foodAsync = ref.watch(foodProvider);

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

    final filtering = _typed || _category != null;
    final foundFoods = foods
        .where((f) => _matches(f.name) && _inCategory([f.category]))
        .toList();
    final searching = _isFood && _typed;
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

    final search = MSearch(
      controller: _searchController,
      placeholder: _isFood ? 'Cari makanan atau warung...' : 'Cari merchant...',
      onChanged: (v) => setState(() => _query = v),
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
                child: _isFood
                    ? const DeliveryLocationRow(compact: true)
                    : search,
              ),
            ],
          ),
        ),
        if (_isFood)
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 8.h),
            child: search,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: _motion(300),
            // The loading is gone before the names are there to read.
            switchOutCurve: Curves.easeInCubic,
            child: foodAsync.isLoading
                ? _loading()
                : foodAsync.hasError
                ? _error(foodAsync.error!)
                : CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      if (!_isFood && !filtering) _title(),
                      if (categories.isNotEmpty)
                        PinnedHeaderSliver(
                          child: _tabs(_categoryTabs(categories)),
                        ),
                      if (foundFoods.isEmpty && foundShops.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyPlate(
                            title: filtering
                                ? 'Tidak ditemukan'
                                : _isFood
                                ? 'Belum ada warung'
                                : 'Belum ada merchant',
                            subtitle: filtering
                                ? 'Coba kata kunci lain.'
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
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: 10.h),
                              itemBuilder: (_, i) {
                                final MapEntry(key: id, value: products) =
                                    foundMenus.entries.elementAt(i);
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
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 24.h,
                                    crossAxisSpacing: 12.w,
                                    mainAxisExtent: 240.h,
                                  ),
                              itemCount: foundFoods.length,
                              itemBuilder: (_, i) => foodCard(foundFoods[i]),
                            ),
                          )
                        else
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: _dishRowHeight,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: EdgeInsets.symmetric(horizontal: 20.w),
                                itemCount: min(foundFoods.length, 10),
                                separatorBuilder: (_, _) =>
                                    SizedBox(width: 14.w),
                                // The second one is cut off, so the row shows it goes on.
                                itemBuilder: (_, i) => SizedBox(
                                  width: 172.w,
                                  child: foodCard(foundFoods[i]),
                                ),
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(child: SizedBox(height: 20.h)),
                      ],
                      if (foundShops.isNotEmpty) ...[
                        if (_isFood)
                          _SectionTitle(
                            filtering ? 'Warung' : 'Rekomendasi warung',
                          )
                        else
                          SliverToBoxAdapter(child: SizedBox(height: 8.h)),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                          sliver: SliverList.separated(
                            itemCount: foundShops.length,
                            separatorBuilder: (_, _) => searching
                                ? SizedBox(height: 10.h)
                                : Divider(
                                    height: 29.h,
                                    color: BaseColor.border,
                                  ),
                            itemBuilder: (_, i) {
                              final shop = foundShops[i];
                              final menu = menuOf[shop.id] ?? const <String>[];
                              void open() => widget.onSelect(shop);
                              return searching
                                  ? FoundShop(
                                      shop: shop,
                                      menu: menu,
                                      onTap: open,
                                    )
                                  : OutletRow(
                                      shop: shop,
                                      menu: menu,
                                      onTap: open,
                                    );
                            },
                          ),
                        ),
                      ],
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: MediaQuery.paddingOf(context).bottom,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (widget.onOpenBasket case final open?) BasketBar(onTap: open),
      ],
    );
  }

  double get _dishRowHeight => 248.h;

  /// None for who turned animations off.
  Duration _motion(int milliseconds) => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: milliseconds);

  Widget _title() => SliverPadding(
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
  );

  /// The same sections as the list, each on its way. What is typed meanwhile is searched
  /// once they are here.
  Widget _loading() => CustomScrollView(
    key: const ValueKey('loading'),
    primary: false,
    physics: const NeverScrollableScrollPhysics(),
    slivers: [
      if (!_isFood && !_typed) _title(),
      SliverToBoxAdapter(child: _tabs(const LoadingTabs())),
      if (_isFood && !_typed) ...[
        const _SectionTitle('Rekomendasi makanan'),
        SliverToBoxAdapter(
          child: SizedBox(height: _dishRowHeight, child: const LoadingDishes()),
        ),
        SliverToBoxAdapter(child: SizedBox(height: 20.h)),
      ],
      if (_isFood)
        _SectionTitle(_typed ? 'Mencari...' : 'Rekomendasi warung')
      else
        SliverToBoxAdapter(child: SizedBox(height: 8.h)),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        sliver: const SliverToBoxAdapter(child: LoadingShops()),
      ),
    ],
  );

  Widget _error(Object error) => SingleChildScrollView(
    key: const ValueKey('error'),
    padding: EdgeInsets.all(24.w),
    child: MEmptyState(
      icon: Icons.error_outline_rounded,
      title: 'Gagal memuat merchant',
      subtitle: AppException.messageOf(error),
      actionLabel: 'Coba lagi',
      onAction: () => ref.invalidate(foodProvider),
    ),
  );

  Widget _categoryTabs(List<String> categories) => ListView.separated(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 20.w),
    itemCount: categories.length + 1,
    separatorBuilder: (_, _) => SizedBox(width: 24.w),
    itemBuilder: (_, i) {
      final category = i == 0 ? null : categories[i - 1];
      return _Tab(
        label: category ?? 'Semua',
        active: _category == category,
        onTap: () => setState(() => _category = category),
      );
    },
  );

  /// The strip that [tabs] are on. It slides away under a search.
  Widget _tabs(Widget tabs) {
    final duration = _motion(250);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BaseColor.canvas,
        // Covers the part of a pixel above, where the list would show through.
        boxShadow: [BoxShadow(color: BaseColor.canvas, offset: Offset(0, -1))],
      ),
      child: ClipRect(
        child: AnimatedAlign(
          alignment: Alignment.bottomCenter,
          heightFactor: _typed ? 0 : 1,
          duration: duration,
          curve: Curves.easeInOut,
          child: AnimatedOpacity(
            opacity: _typed ? 0 : 1,
            duration: duration,
            child: IgnorePointer(
              ignoring: _typed,
              child: Container(
                height: 48.h,
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: BaseColor.border)),
                ),
                child: tabs,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A kind of food, underlined while it is the one shown.
class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? BaseColor.brand : BaseColor.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: BaseTypography.body.copyWith(
            fontWeight: FontWeight.w500,
            color: active ? BaseColor.inkHi : BaseColor.inkLo,
          ),
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 14.h),
    sliver: SliverToBoxAdapter(child: StepHeading(label)),
  );
}
