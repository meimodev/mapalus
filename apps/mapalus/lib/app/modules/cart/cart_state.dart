import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'cart_state.freezed.dart';

@freezed
abstract class CartState with _$CartState {
  const factory CartState({
    @Default([]) List<ProductOrder> productOrders,
    @Default('') String count,
    @Default('') String weight,
    @Default('') String price,
    @Default('') String note,
    @Default(false) bool isCardCartVisible,
    @Default('') String voucherCode,
    @Default(0) double voucherDiscount,
  }) = _CartState;
}
