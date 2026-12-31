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
    // For people to read out. The database gives it; 0 until then.
    @Default(0) int number,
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
    @Default(0) double serviceFee,
    // Agreed when the order was placed; 0 on orders from before ADR-0014.
    @Default(0) double commissionRate,
    // What the kurir's balance paid at the claim; null if nothing was cut.
    double? courierCut,
    // Empty until a kurir claims the order (CONTEXT.md "Pengantaran lewat kurir").
    @Default('') String driverId,
    @Default('') String driverName,
    @Default('') String driverPhone,
    @TimestampToDateTimeConverter() DateTime? confirmedAt,

    /// When the shop said it is ready for the kurir.
    @TimestampToDateTimeConverter() DateTime? readyAt,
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

  /// The shop's price of everything in it: no ongkir, no service fee, no voucher.
  double get foodPrice =>
      products.fold(0, (sum, item) => sum + item.totalPrice);

  // The database multiplies exactly: 180 at 17.5% is 31.5, but 31.499999999999996 in Dart.
  double get commission => double.parse(
    (foodPrice * commissionRate).toStringAsFixed(4),
  ).roundToDouble();

  /// What the shop keeps.
  double get shopIncome => foodPrice - commission;

  /// Whether [shopIncome] is earned by now. The shop also keeps its money for goods that a kurir took
  /// and nobody paid for (ADR-0014).
  bool get countsAsIncome =>
      status == OrderStatus.delivered ||
      status == OrderStatus.finished ||
      (status == OrderStatus.canceled && pickedUpAt != null);

  /// What the voucher took off.
  double get discount => foodPrice + deliveryFee + serviceFee - totalAmount;

  /// What to show as the payment's status. Nothing updates the stored one, and cash is paid on delivery.
  PaymentStatus get paymentStatus => switch (status) {
    OrderStatus.delivered || OrderStatus.finished
        when payment.method == PaymentMethod.cash =>
      PaymentStatus.delivered,
    OrderStatus.canceled || OrderStatus.rejected => PaymentStatus.canceled,
    _ => payment.status,
  };
}
