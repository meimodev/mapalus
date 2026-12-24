import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus/app/modules/cart/cart_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'order_summary_state.freezed.dart';

/// Checkout aggregator state. Owns **only** the choices that originate here —
/// delivery location, waktu pengantaran, payment — plus the reference data
/// loaded once (partner, modifiers, slots). Products, weight and voucher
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
    @Default([]) List<DeliveryTime> deliveryTimes,
  }) = _OrderSummaryState;
}

extension OrderSummaryStateX on OrderSummaryState {
  double computeDistance() {
    if (deliveryLocation == null || partner?.location == null) return 0;
    final origin = partner!.location!;
    // (0,0) is the "Belum diatur" sentinel — a partner whose map point was
    // never set (see docs/adr/0010-partner-map-point-ongkir-origin.md).
    // Measuring from open ocean would explode the ongkir, so contribute no
    // distance: the fee falls back to its base/weight component.
    if (origin.latitude == 0 && origin.longitude == 0) return 0;
    final destination = deliveryLocation!;
    return Utils.calculateDistance(
      originLatitude: origin.latitude,
      originLongitude: origin.longitude,
      destinationLatitude: destination.latitude,
      destinationLongitude: destination.longitude,
    );
  }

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

  /// Grand total: basket subtotal + effective ongkir − voucher discount.
  double total(CartState cart) =>
      cart.productPrice + effectiveDeliveryFee(cart) - cart.voucherDiscount;
}
