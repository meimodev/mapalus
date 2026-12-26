import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus/app/modules/cart/cart_state.dart';
import 'package:mapalus/app/modules/order_summary/delivery_location_controller.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'order_summary_state.freezed.dart';

/// Checkout aggregator state. Owns **only** the choices that originate here —
/// waktu pengantaran, payment — plus the reference data loaded once (partner,
/// modifiers, slots). The delivery location is a copy of the one shared by the
/// whole flow, [DeliveryLocationNotifier]. Products, weight and voucher
/// are NOT stored: they are derived live from the [CartState] (single source of
/// truth). See docs/adr/0002-cart-single-source-of-truth.md.
@freezed
abstract class OrderSummaryState with _$OrderSummaryState {
  const factory OrderSummaryState({
    Partner? partner,
    @Default(false) bool selectionLoading,
    Location? deliveryLocation,
    DeliveryTime? deliveryTime,
    String? deliveryTimeText,
    PaymentMethod? paymentMethod,
    String? paymentMethodText,
    @Default(false) bool enableMainButton,
    DeliveryModifiers? modifiers,
    @Default(0) double serviceFee,
    @Default([]) List<DeliveryTime> deliveryTimes,
  }) = _OrderSummaryState;
}

extension OrderSummaryStateX on OrderSummaryState {
  /// 0 without a map point on either side: the fee falls back to its base/weight component.
  double computeDistance() => switch (deliveryLocation) {
    final to? => partner?.distanceKmTo(to) ?? 0,
    null => 0,
  };

  /// Raw ongkir, derived from the chosen location and the *live* basket weight.
  /// Recomputes automatically wherever it is read — no stored field to forget.
  double deliveryFee(CartState cart) => _fee(cart, 0);

  /// Delivery fee actually charged after the off-peak discount of the slot.
  double effectiveDeliveryFee(CartState cart) =>
      _fee(cart, deliveryTime?.discount ?? 0);

  double deliveryDiscount(CartState cart) =>
      deliveryFee(cart) - effectiveDeliveryFee(cart);

  double _fee(CartState cart, double slotDiscount) => deliveryLocation == null
      ? 0
      : modifiers?.chargedFee(
              distanceKm: computeDistance(),
              weightGram: cart.productWeight,
              slotDiscount: slotDiscount,
            ) ??
            0;

  /// Grand total: basket subtotal + effective ongkir + service fee − voucher discount.
  double total(CartState cart) =>
      cart.productPrice +
      effectiveDeliveryFee(cart) +
      serviceFee -
      cart.voucherDiscount;
}
