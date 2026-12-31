import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'pool_order.freezed.dart';
part 'pool_order.g.dart';

/// An order no kurir has claimed. All a kurir may know before claiming it: nothing of the customer.
@freezed
abstract class PoolOrder with _$PoolOrder {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory PoolOrder({
    required String id,
    @Default(0) int number,
    required String partnerName,
    Location? partnerLocation,

    /// Kilometers from the shop to the customer.
    double? distance,

    /// Only the names and quantities.
    @Default([]) List<ProductOrder> products,

    /// In grams.
    double? weight,

    /// What the customer pays the kurir, ongkir included.
    @Default(0) double total,
    required double deliveryFee,

    /// What claiming it takes from the kurir's balance.
    @Default(0) double amount,
    DeliveryTime? selectedTime,
    @TimestampToDateTimeConverter() DateTime? selectedDate,

    /// When the shop has it ready.
    @TimestampToDateTimeConverter() DateTime? readyAt,

    /// Needs a kurir now: it rings, and is not in the queue. ADR-0021.
    @Default(false) bool due,

    /// The number of the order this kurir already fetches from the same shop.
    int? joins,
  }) = _PoolOrder;

  factory PoolOrder.fromJson(Map<String, Object?> json) =>
      _$PoolOrderFromJson(json);
}
