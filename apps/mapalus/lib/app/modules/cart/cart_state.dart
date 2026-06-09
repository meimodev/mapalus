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
    Voucher? voucher,
  }) = _CartState;
}

extension CartStateX on CartState {
  /// Raw product subtotal (qty × price) — the basket's single price source.
  double get productPrice => productOrders.fold<double>(
    0,
    (sum, po) => sum + po.quantity * po.product.price,
  );

  /// Total basket weight in grams.
  double get productWeight => productOrders.fold<double>(
    0,
    (sum, po) => sum + po.quantity * po.product.weight,
  );

  /// Money taken off by the chosen voucher: a fraction of the subtotal, capped
  /// by [Voucher.maximumDiscount] when set. Zero when no voucher / below the
  /// voucher's minimum order.
  double get voucherDiscount {
    final v = voucher;
    if (v == null) return 0;
    if (v.minimumOrder > 0 && productPrice < v.minimumOrder) return 0;
    final raw = productPrice * v.discount;
    if (v.maximumDiscount > 0 && raw > v.maximumDiscount) {
      return v.maximumDiscount;
    }
    return raw;
  }
}
