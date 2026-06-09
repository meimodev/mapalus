import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus/app/modules/cart/cart_state.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'order_summary_state.freezed.dart';

/// Checkout aggregator state. Owns **only** the choices that originate here —
/// delivery location, waktu pengantaran, payment — plus the reference data
/// loaded once (partner, modifiers, user, slots). Products, weight and voucher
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
    UserApp? user,
    @Default([]) List<DeliveryTime> deliveryTimes,
  }) = _OrderSummaryState;
}

extension OrderSummaryStateX on OrderSummaryState {
  double computeDistance() {
    if (deliveryLocation == null || partner?.location == null) return 0;
    final origin = partner!.location!;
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
  double deliveryFee(CartState cart) {
    if (deliveryLocation == null || modifiers == null) return 0;
    final weight = cart.productWeight;
    if (weight == 0) return 0;
    return modifiers!.feeFor(distanceKm: computeDistance(), weightGram: weight);
  }

  /// Off-peak ongkir discount for the chosen slot (fraction of [deliveryFee]).
  double deliveryDiscount(CartState cart) {
    final fraction = deliveryTime?.discount ?? 0;
    if (fraction <= 0) return 0;
    return deliveryFee(cart) * fraction;
  }

  /// Delivery fee actually charged after the slot discount.
  double effectiveDeliveryFee(CartState cart) =>
      deliveryFee(cart) - deliveryDiscount(cart);

  /// Grand total: basket subtotal + effective ongkir − voucher discount.
  double total(CartState cart) =>
      cart.productPrice + effectiveDeliveryFee(cart) - cart.voucherDiscount;
}
