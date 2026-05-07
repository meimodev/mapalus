import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'grocery_state.dart';

part 'grocery_controller.g.dart';

@riverpod
class GroceryNotifier extends _$GroceryNotifier {
  static const _pageSize = 10;

  @override
  Future<GroceryState> build() async {
    final categories = [
      Category(
        name: 'Bahan Makanan',
        imageUrl: 'https://i.ibb.co/mJmZQkW/category-bahan-makanan.jpg',
        asset: 'assets/images/category-bahan-makanan.jpeg',
      ),
      Category(
        name: 'Lauk Pauk',
        imageUrl: 'https://i.ibb.co/LgdQZXS/category-lauk-pauk.jpg',
        asset: 'assets/images/category-lauk-pauk.jpeg',
      ),
      Category(
        name: 'Bumbu Dapur',
        imageUrl: 'https://i.ibb.co/HhgsbGZ/category-bumbu-dapur.jpg',
        asset: 'assets/images/category-bumbu-dapur.jpeg',
      ),
      Category(
        name: 'Sayuran',
        imageUrl: 'https://i.ibb.co/M5jXDRG/category-sayuran.jpg',
        asset: 'assets/images/category-sayuran.jpeg',
      ),
      Category(
        name: 'Buah',
        imageUrl: 'https://i.ibb.co/cc7QcY6/category-buah.jpg',
        asset: 'assets/images/category-buah.jpeg',
      ),
      Category(
        name: 'Bahan Kue',
        imageUrl: 'https://i.ibb.co/3M4jN9F/category-bahan-kue.jpg',
        asset: 'assets/images/category-bahan-kue.jpeg',
      ),
      Category(
        name: 'Paket Hemat',
        imageUrl: 'https://i.ibb.co/CHLm43X/category-paket.jpg',
        asset: 'assets/images/category-paket.jpg',
      ),
    ];
    categories.shuffle();

    return GroceryState(categories: categories, canLoadingMain: true);
  }

  void addToCart(ProductOrder productOrder) {
    final current = state.value;
    if (current == null) return;

    final index = current.productOrders.indexWhere(
      (e) => e.product == productOrder.product,
    );
    final exist = index != -1 ? current.productOrders[index] : null;
    if (exist != null) {
      _calculateCartData(current.productOrders);
      return;
    }

    final updated = [...current.productOrders, productOrder];
    state = AsyncData(
      current.copyWith(productOrders: updated, isCardCartVisible: true),
    );
    _calculateCartData(updated);
  }

  void deleteItemFromCart(ProductOrder productOrder) {
    final current = state.value;
    if (current == null) return;

    final updated = List<ProductOrder>.of(current.productOrders)
      ..remove(productOrder);
    _calculateCartData(updated);
  }

  void _calculateCartData(List<ProductOrder> orders) {
    final current = state.value;
    if (current == null) return;

    double total = 0;
    int count = 0;
    double weight = 0;
    for (var e in orders) {
      total += e.totalPrice;
      count++;
      weight += e.quantity;
    }

    state = AsyncData(
      current.copyWith(
        productOrders: orders,
        totalPrice: total.formatNumberToCurrency(),
        cartOverview: '$count Produk, $weight Kilogram',
        isCardCartVisible: count > 0,
      ),
    );
  }

  void onChangedSearchText(String text) async {
    final current = state.value;
    if (current == null) return;

    state = AsyncData(current.copyWith(canLoadingMain: true));

    if (text.length > 1) {
      final searched = current.tempSearchedProducts.where((e) {
        final nameMatch = e.name.toLowerCase().trim().contains(
          text.toLowerCase().trim(),
        );
        final catMatch = e.category.toLowerCase().trim().contains(
          text.toLowerCase().trim(),
        );
        return nameMatch || catMatch;
      }).toList();

      final display = searched.length > _pageSize
          ? searched.sublist(0, _pageSize)
          : searched;

      state = AsyncData(
        current.copyWith(
          tempProducts: searched,
          displayProducts: display,
          currentIndex: display.length > _pageSize ? _pageSize : display.length,
          isNoMoreProductsToDisplay: searched.length <= _pageSize,
          canLoadingMain: false,
        ),
      );
    } else {
      state = AsyncData(
        current.copyWith(
          tempProducts: List.from(current.tempSearchedProducts),
          displayProducts: current.tempSearchedProducts.length > _pageSize
              ? current.tempSearchedProducts.sublist(0, _pageSize)
              : current.tempSearchedProducts,
          currentIndex: 0,
          isNoMoreProductsToDisplay: false,
          canLoadingMain: false,
        ),
      );
    }
  }

  void onPressedCategories(Category category) {
    onChangedSearchText(category.name);
  }
}
