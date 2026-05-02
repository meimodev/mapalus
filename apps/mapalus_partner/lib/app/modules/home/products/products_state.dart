import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'products_state.freezed.dart';

@freezed
abstract class HomeProductsState with _$HomeProductsState {
  const factory HomeProductsState({
    @Default([]) List<Product> products,
    @Default([]) List<Product> tempSearchProduct,
    @Default(true) bool loading,
  }) = _HomeProductsState;
}
