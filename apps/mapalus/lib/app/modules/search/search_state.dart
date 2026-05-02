import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'search_state.freezed.dart';

@freezed
abstract class SearchState with _$SearchState {
  const factory SearchState({
    @Default([]) List<ProductOrder> productOrders,
    @Default([]) List<Product> products,
    @Default([]) List<Product> tempProducts,
    @Default(true) bool loading,
  }) = _SearchState;
}
