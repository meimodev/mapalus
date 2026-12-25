import 'dart:math';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

part 'food_state.freezed.dart';

@freezed
abstract class FoodState with _$FoodState {
  const factory FoodState({
    @Default([]) List<ProductOrder> productOrders,
    @Default([]) List<Partner> partners,
    @Default([]) List<Product> products,
    @Default(true) bool loading,
  }) = _FoodState;
}

extension XFoodState on FoodState {
  /// Shops that sell something of [type], best rated first. Unrated shops come last, by name.
  List<Partner> shopsFor(ProductType type) {
    final sellers = {
      for (final product in products)
        if (product.type == type) product.partnerId,
    };
    return partners.where((shop) => sellers.contains(shop.id)).toList()
      ..sort((a, b) {
        final byRating = b.rating.compareTo(a.rating);
        return byRating != 0 ? byRating : a.name.compareTo(b.name);
      });
  }

  /// Food on sale: one from every shop, best rated shop first, then a second one from each, so that
  /// no shop fills the list. Within a shop, food with a photo comes first.
  // ponytail: a shop's rating is the only signal; rank by sales once the database counts them.
  List<Product> get foods {
    final menus = [
      for (final shop in shopsFor(ProductType.food))
        products
            .where((p) => p.type == ProductType.food && p.partnerId == shop.id)
            .toList()
          ..sort((a, b) {
            if (a.image.isEmpty != b.image.isEmpty) {
              return a.image.isEmpty ? 1 : -1;
            }
            return a.name.compareTo(b.name);
          }),
    ];
    final longest = menus.fold(0, (most, menu) => max(most, menu.length));
    return [
      for (var i = 0; i < longest; i++)
        for (final menu in menus)
          if (i < menu.length) menu[i],
    ];
  }
}
