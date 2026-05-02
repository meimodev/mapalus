import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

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
