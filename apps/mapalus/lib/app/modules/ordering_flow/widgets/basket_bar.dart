import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Sums up the basket at the foot of a screen, and opens it. Nothing while it is empty.
class BasketBar extends ConsumerWidget {
  const BasketBar({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final basket = ref.watch(cartProvider);
    final orders = basket.productOrders;
    // Laundry is ordered in its own flow, which has no Keranjang.
    if (orders.isEmpty ||
        orders.any((order) => order.product.type == ProductType.laundry)) {
      return const SizedBox.shrink();
    }
    final shops = ref.watch(foodProvider).value?.partners ?? const <Partner>[];
    return MFloatingCartBar(
      itemCount: orders.fold(0, (sum, order) => sum + order.quantity.toInt()),
      title: orders.map((order) => order.product.name).join(', '),
      subtitle: shops.where((shop) => basket.isFor(shop.id)).firstOrNull?.name,
      totalLabel: basket.productPrice.formatNumberToCurrency(),
      onTap: onTap,
    );
  }
}
