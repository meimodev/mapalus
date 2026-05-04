import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class StepProductSelection extends ConsumerStatefulWidget {
  const StepProductSelection({
    super.key,
    required this.initialType,
    required this.onNext,
  });

  final String? initialType;
  final VoidCallback onNext;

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
    var filtered = products;

    if (_selectedType != null) {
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
      return const LoadingWrapper(
        loading: true,
        child: SizedBox.shrink(),
      );
    }

    if (foodAsync.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: BaseColor.danger),
              Gap.h12,
              Text(
                'Gagal memuat produk',
                style: BaseTypography.bodyMedium.copyWith(color: BaseColor.danger),
              ),
              Gap.h8,
              Text(
                '${foodAsync.error}',
                style: BaseTypography.small.toMuted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final allProducts = foodAsync.value?.products ?? <Product>[];

    final isLoading = foodAsync.isLoading;
    final displayedProducts = _filterProducts(allProducts);

    final cartCount = cartState.productOrders.length;
    final cartPrice = cartState.productOrders.fold<double>(
      0,
      (total, po) => total + (po.quantity * po.product.price),
    );

    return LoadingWrapper(
      loading: isLoading,
      child: Column(
        children: [
          // ── Search Bar ─────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(
              BaseSize.w20,
              BaseSize.h12,
              BaseSize.w20,
              0,
            ),
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: BaseColor.surface,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                border: Border.all(color: BaseColor.border),
              ),
              child: TextField(
                controller: _searchController,
                style: BaseTypography.body,
                cursorColor: BaseColor.accent,
                decoration: InputDecoration(
                  hintText: 'Cari produk...',
                  hintStyle: BaseTypography.body.toMuted,
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: BaseColor.muted,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: BaseColor.muted,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    vertical: BaseSize.h4,
                  ),
                ),
                onChanged: (value) =>
                    setState(() => _searchQuery = value),
              ),
            ),
          ),

          Gap.h12,

          // ── Category Pills ─────────────────────────────────────────────
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: BaseSize.w20),
              children: [
                _CategoryPill(
                  label: 'Semua',
                  active: _selectedType == null,
                  onTap: () =>
                      setState(() => _selectedType = null),
                ),
                Gap.w8,
                _CategoryPill(
                  label: 'Makanan',
                  active: _selectedType == ProductType.food,
                  onTap: () =>
                      setState(() => _selectedType = ProductType.food),
                ),
                Gap.w8,
                _CategoryPill(
                  label: 'Sembako',
                  active: _selectedType == ProductType.grocery,
                  onTap: () =>
                      setState(() => _selectedType = ProductType.grocery),
                ),
              ],
            ),
          ),

          Gap.h12,

          // ── Product Grid ───────────────────────────────────────────────
          Expanded(
            child: displayedProducts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: BaseColor.muted,
                        ),
                        Gap.h12,
                        Text(
                          'Tidak ada produk',
                          style: BaseTypography.heading.toMuted,
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      BaseSize.w20,
                      0,
                      BaseSize.w20,
                      12,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: displayedProducts.length,
                    itemBuilder: (_, index) => _ProductCard(
                      product: displayedProducts[index],
                      cartState: cartState,
                    ),
                  ),
          ),

          // ── Cart Pill Bottom Bar ───────────────────────────────────────
          SafeArea(
            top: false,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.bottomCenter,
              child: cartCount > 0
                  ? GestureDetector(
                      onTap: widget.onNext,
                      child: Container(
                        margin: EdgeInsets.fromLTRB(
                          BaseSize.w20,
                          0,
                          BaseSize.w20,
                          BaseSize.h8,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: BaseSize.w16,
                          vertical: BaseSize.h12,
                        ),
                        decoration: BoxDecoration(
                          color: BaseColor.accent,
                          borderRadius:
                              BorderRadius.circular(BaseSize.radiusMd),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              color: BaseColor.background,
                              size: 18,
                            ),
                            Gap.w8,
                            Expanded(
                              child: _BouncyPrice(
                                text: '$cartCount item · ${cartPrice.formatNumberToCurrency()}',
                              ),
                            ),
                            Text(
                              'Lanjut ▸',
                              style: BaseTypography.body.copyWith(
                                color: BaseColor.background,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
          vertical: BaseSize.h4,
        ),
        decoration: BoxDecoration(
          color: active ? BaseColor.accent : BaseColor.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? BaseColor.accent : BaseColor.border,
          ),
        ),
        child: Text(
          label,
          style: BaseTypography.small.copyWith(
            color: active ? BaseColor.background : BaseColor.muted,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({
    required this.product,
    required this.cartState,
  });

  final Product product;
  final CartState cartState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final existing = cartState.productOrders.cast<ProductOrder?>().firstWhere(
          (po) => po?.product.id == product.id,
          orElse: () => null,
        );
    final quantity = existing?.quantity ?? 0;

    return GestureDetector(
      onTap: quantity == 0
          ? () => _addToCart(ref, 1)
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Image ────────────────────────────────────────────────────
            Expanded(
              flex: 3,
              child: Container(
                color: BaseColor.background,
                child: product.image.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: product.image,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => const Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 24,
                            color: BaseColor.muted,
                          ),
                        ),
                        errorWidget: (_, _, _) => const Center(
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            size: 24,
                            color: BaseColor.muted,
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 24,
                          color: BaseColor.muted,
                        ),
                      ),
              ),
            ),

            // ── Info + Stepper ───────────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(BaseSize.w8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: BaseTypography.small,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (product.unit != null)
                    Text(
                      'per ${product.unit!.translate}',
                      style: BaseTypography.tab.toMuted,
                    ),
                  Gap.h4,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        product.price.formatNumberToCurrency(),
                        style: BaseTypography.small.toAccent.bold,
                      ),
                      if (quantity == 0)
                        _AddButton(onTap: () => _addToCart(ref, 1))
                      else
                        _Stepper(
                          quantity: quantity.toInt(),
                          onDecrement: () =>
                              _addToCart(ref, quantity.toInt() - 1),
                          onIncrement: () =>
                              _addToCart(ref, quantity.toInt() + 1),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart(WidgetRef ref, int newQty) {
    ref.read(cartProvider.notifier).addOrUpdateProduct(
      ProductOrder(
        product: product,
        quantity: newQty.toDouble().clamp(0, double.infinity),
        totalPrice: newQty * product.price,
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: BaseColor.accentSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.add_rounded,
          size: 16,
          color: BaseColor.accent,
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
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
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: BaseColor.accentSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.remove_rounded,
              size: 14,
              color: BaseColor.accent,
            ),
          ),
        ),
        Gap.w8,
        Text(
          '$quantity',
          style: BaseTypography.small.bold.toAccent,
        ),
        Gap.w8,
        GestureDetector(
          onTap: onIncrement,
          child: Container(
            width: 22,
            height: 22,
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

class _BouncyPrice extends StatefulWidget {
  const _BouncyPrice({required this.text});

  final String text;

  @override
  State<_BouncyPrice> createState() => _BouncyPriceState();
}

class _BouncyPriceState extends State<_BouncyPrice>
    with TickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didUpdateWidget(covariant _BouncyPrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => Transform.translate(
        offset: Offset(
          0,
          -6 * Curves.elasticOut.transform(_controller.value),
        ),
        child: child,
      ),
      child: Text(
        widget.text,
        style: BaseTypography.body.copyWith(
          color: BaseColor.background,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
