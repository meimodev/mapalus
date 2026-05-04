import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'order_summary_state.freezed.dart';

@freezed
abstract class OrderSummaryState with _$OrderSummaryState {
  const factory OrderSummaryState({
    @Default([]) List<ProductOrder> products,
    Partner? partner,
    @Default(false) bool selectionLoading,
    Location? deliveryLocation,
    DeliveryTime? deliveryTime,
    String? deliveryTimeText,
    PaymentMethod? paymentMethod,
    String? paymentMethodText,
    Voucher? voucher,
    @Default(false) bool enableMainButton,
    DeliveryModifiers? modifiers,
    @Default(0) double distance,
    @Default(0) double deliveryFee,
    UserApp? user,
    @Default([]) List<DeliveryTime> deliveryTimes,
  }) = _OrderSummaryState;
}

extension OrderSummaryStateX on OrderSummaryState {
  double get productWeight {
    if (products.isEmpty) return 0;
    return products.fold<double>(
      0,
      (sum, element) => sum + (element.quantity * element.product.weight),
    );
  }

  double get productPrice {
    if (products.isEmpty) return 0;
    return products.fold<double>(
      0,
      (sum, element) => sum + (element.quantity * element.product.price),
    );
  }

  double get discountedValue {
    if (voucher == null) return 0;
    return productPrice * voucher!.discount;
  }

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

  double get total => (productPrice + deliveryFee) - discountedValue;
}
