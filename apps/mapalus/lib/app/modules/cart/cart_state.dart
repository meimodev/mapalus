import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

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
    Voucher? voucher,
  }) = _CartState;
}

extension CartStateX on CartState {
  /// Whether the basket already holds something from this partner.
  bool isFor(String partnerId) =>
      productOrders.isNotEmpty &&
      productOrders.first.product.partnerId == partnerId;

  /// Product subtotal — the basket's single price source.
  double get productPrice => productOrders.fold<double>(
    0,
    (sum, po) => sum + lineTotal(po.quantity, po.product.price),
  );

  /// Total basket weight in grams.
  double get productWeight => productOrders.fold<double>(
    0,
    (sum, po) => sum + po.quantity * po.product.weight,
  );

  /// Money taken off by the chosen voucher.
  double get voucherDiscount => voucher?.discountOn(productPrice) ?? 0;
}
