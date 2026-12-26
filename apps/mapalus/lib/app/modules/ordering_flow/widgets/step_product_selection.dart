import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/basket_bar.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/consumer_product_detail_screen.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class StepProductSelection extends ConsumerStatefulWidget {
  const StepProductSelection({
    super.key,
    required this.initialType,
    required this.onNext,
    this.partnerId,
  });

  final String? initialType;
  final VoidCallback onNext;

  /// When set, the list is scoped to a single merchant's menu (food flow,
  /// step "Menu") and the food/grocery type chips are hidden.
  final String? partnerId;

  @override
  ConsumerState<StepProductSelection> createState() =>
      StepProductSelectionState();
}

class StepProductSelectionState extends ConsumerState<StepProductSelection> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  ProductType? _selectedType;

  @override
  void initState() {
    super.initState();
    if (widget.initialType == 'food') {
      _selectedType = ProductType.food;
    } else if (widget.initialType == 'grocery') {
      _selectedType = ProductType.grocery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filterProducts(List<Product> products) {
    // Laundry is sold per kg in its own flow.
    var filtered = products
        .where((p) => p.type != ProductType.laundry)
        .toList();
    if (widget.partnerId != null) {
      filtered = filtered
          .where((p) => p.partnerId == widget.partnerId)
          .toList();
    } else if (_selectedType != null) {
      filtered = filtered.where((p) => p.type == _selectedType).toList();
    }
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final foodAsync = ref.watch(foodProvider);
    final cartState = ref.watch(cartProvider);

    if (foodAsync.isLoading) {
      return const LoadingWrapper(loading: true, child: SizedBox.shrink());
    }

    if (foodAsync.hasError) {
      return Padding(
        padding: EdgeInsets.all(24.w),
        child: MEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat produk',
          subtitle: AppException.messageOf(foodAsync.error!),
          actionLabel: 'Coba lagi',
          onAction: () => ref.invalidate(foodProvider),
        ),
      );
    }

    final allProducts = foodAsync.value?.products ?? <Product>[];
    final displayed = _filterProducts(allProducts);
    final shop = foodAsync.value?.partners
        .where((shop) => shop.id == widget.partnerId)
        .firstOrNull;
    final back = Semantics(
      button: true,
      label: 'Kembali',
      child: const MCircleBack(),
    );

    return LoadingWrapper(
      loading: foodAsync.isLoading,
      child: Column(
        children: [
          if (shop != null)
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 0),
              child: Row(
                children: [
                  back,
                  SizedBox(width: 12.w),
                  Expanded(child: ShopHeader(shop)),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
            child: Row(
              children: [
                // Belanja has no shop, and a basket may be from one no longer listed.
                if (shop == null) ...[back, SizedBox(width: 12.w)],
                Expanded(
                  child: MSearch(
                    controller: _searchController,
                    placeholder: 'Cari produk...',
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          if (widget.partnerId == null) ...[
            SizedBox(
              height: 36.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                children: [
                  MChip(
                    label: 'Semua',
                    active: _selectedType == null,
                    onTap: () => setState(() => _selectedType = null),
                  ),
                  SizedBox(width: 8.w),
                  MChip(
                    label: 'Makanan',
                    active: _selectedType == ProductType.food,
                    onTap: () =>
                        setState(() => _selectedType = ProductType.food),
                  ),
                  SizedBox(width: 8.w),
                  MChip(
                    label: 'Sembako',
                    active: _selectedType == ProductType.grocery,
                    onTap: () =>
                        setState(() => _selectedType = ProductType.grocery),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
          ],
          Expanded(
            child: displayed.isEmpty
                ? const MEmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Tidak ada produk',
                    subtitle: 'Coba kategori atau kata kunci lain.',
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 12.h),
                    separatorBuilder: (_, _) => SizedBox(height: 14.h),
                    itemCount: displayed.length,
                    itemBuilder: (_, i) =>
                        _Product(product: displayed[i], cartState: cartState),
                  ),
          ),
          BasketBar(onTap: widget.onNext),
        ],
      ),
    );
  }
}

class _Product extends ConsumerWidget {
  const _Product({required this.product, required this.cartState});

  final Product product;
  final CartState cartState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final existing = cartState.productOrders.cast<ProductOrder?>().firstWhere(
      (po) => po?.product.id == product.id,
      orElse: () => null,
    );
    final qty = (existing?.quantity ?? 0).toInt();

    return MenuRow(
      product: product,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ConsumerProductDetailScreen(product: product),
        ),
      ),
      stepper: MQtyStepper(
        qty: qty,
        onAdd: product.hasStockFor(qty + 1)
            ? () => _addToCart(context, ref, qty + 1)
            : null,
        onSub: () => _addToCart(context, ref, qty - 1),
      ),
    );
  }

  Future<void> _addToCart(
    BuildContext context,
    WidgetRef ref,
    int newQty,
  ) async {
    if (!await confirmNewBasket(context, ref, product) || !context.mounted) {
      return;
    }
    ref
        .read(cartProvider.notifier)
        .addOrUpdateProduct(
          ProductOrder(
            product: product,
            quantity: newQty.toDouble().clamp(0, double.infinity),
            totalPrice: lineTotal(newQty.toDouble(), product.price),
          ),
        );
  }
}
