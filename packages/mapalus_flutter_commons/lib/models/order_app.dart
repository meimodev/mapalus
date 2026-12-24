import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'order_app.freezed.dart';
part 'order_app.g.dart';

@freezed
abstract class OrderApp with _$OrderApp {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory OrderApp({
    required String id,
    required List<ProductOrder> products,
    required String partnerId,
    required OrderStatus status,
    @TimestampToDateTimeConverter() required DateTime lastUpdate,
    @TimestampToDateTimeConverter() required DateTime createdAt,
    @Default('') String note,
    required UserApp orderBy,
    required Payment payment,
    OrderDelivery? delivery,
    Rating? rating,
    Voucher? voucher,
    @Default('') String partnerName,
    @Default('') String cancelReason,
    @Default(0) double totalAmount,
    @Default(0) double deliveryFee,
    // Driver-fulfilled delivery (CONTEXT.md "Pengantaran lewat kurir").
    // fulfillment defaults to self-deliver so legacy orders keep their behaviour.
    @Default(FulfillmentType.selfDeliver) FulfillmentType fulfillment,
    @Default('') String driverId,
    @Default('') String driverName,
    @Default('') String driverPhone,
    @TimestampToDateTimeConverter() DateTime? confirmedAt,
    @TimestampToDateTimeConverter() DateTime? claimedAt,
    @TimestampToDateTimeConverter() DateTime? pickedUpAt,
    @TimestampToDateTimeConverter() DateTime? deliveredAt,
    @TimestampToDateTimeConverter() DateTime? finishedAt,
  }) = _OrderApp;

  factory OrderApp.fromJson(Map<String, Object?> json) =>
      _$OrderAppFromJson(json);
}

extension XOrderApp on OrderApp {
  /// Whether [other] asks for exactly this: everything the customer chose, and the total they saw.
  bool sameContentsAs(OrderApp other) => _contents == other._contents;

  Object get _contents => (
    [
      for (final item in products) '${item.product.id} ${item.quantity}',
    ].join(','),
    delivery?.destination.place,
    delivery?.destination.detail,
    // The database keeps fewer decimals than a map point has; six is about 10 cm.
    delivery?.destination.latitude.toStringAsFixed(6),
    delivery?.destination.longitude.toStringAsFixed(6),
    delivery?.selectedTime.name,
    payment.method,
    voucher?.code,
    note,
    totalAmount.round(),
  );

  /// What to show as the payment's status. Nothing updates the stored one, and cash is paid on delivery.
  PaymentStatus get paymentStatus => switch (status) {
    OrderStatus.delivered || OrderStatus.finished
        when payment.method == PaymentMethod.cash =>
      PaymentStatus.delivered,
    OrderStatus.canceled || OrderStatus.rejected => PaymentStatus.canceled,
    _ => payment.status,
  };
}
