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
  Set<String> get openShopIds {
    final now = DateTime.now();
    return {
      for (final shop in partners)
        if (shop.isOpenAt(now)) shop.id,
    };
  }

  /// Shops that sell something of [type], best rated first. Unrated shops come last, by name, and
  /// closed ones after every open one.
  List<Partner> shopsFor(ProductType type) {
    final sellers = {
      for (final product in products)
        if (product.type == type) product.partnerId,
    };
    final open = openShopIds;
    return partners.where((shop) => sellers.contains(shop.id)).toList()
      ..sort((a, b) {
        final (aOpen, bOpen) = (open.contains(a.id), open.contains(b.id));
        if (aOpen != bOpen) return aOpen ? -1 : 1;
        final byRating = b.rating.compareTo(a.rating);
        return byRating != 0 ? byRating : a.name.compareTo(b.name);
      });
  }

  /// Food on sale: one from every shop, best rated shop first, then a second one from each, so that
  /// no shop fills the list. Closed shops only follow after all of that. Within a shop, food with a
  /// photo comes first.
  // ponytail: only a shop's rating counts; rank by the food's own once most food has one.
  List<Product> get foods {
    final open = openShopIds;
    final shops = shopsFor(ProductType.food);
    return [
      ..._inTurns(shops.where((shop) => open.contains(shop.id))),
      ..._inTurns(shops.where((shop) => !open.contains(shop.id))),
    ];
  }

  List<Product> _inTurns(Iterable<Partner> shops) {
    final menus = [
      for (final shop in shops)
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
