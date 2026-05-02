import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'grocery_state.freezed.dart';

@freezed
abstract class GroceryState with _$GroceryState {
  const factory GroceryState({
    @Default([]) List<ProductOrder> productOrders,
    @Default(false) bool isCardCartVisible,
    @Default(false) bool isCardOrderVisible,
    @Default('') String totalPrice,
    @Default('') String cartOverview,
    OrderApp? latestOrder,
    @Default(0) int unfinishedOrderCount,
    @Default(false) bool canLoadingProducts,
    @Default(true) bool canLoadingMain,
    @Default(false) bool isNoMoreProductsToDisplay,
    @Default([]) List<Product> displayProducts,
    @Default([]) List<Product> tempProducts,
    @Default([]) List<Product> tempSearchedProducts,
    @Default(false) bool isSearchingProduct,
    @Default([]) List<Category> categories,
    @Default(0) int currentIndex,
  }) = _GroceryState;
}
