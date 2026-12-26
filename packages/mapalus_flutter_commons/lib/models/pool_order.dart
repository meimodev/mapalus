import 'package:freezed_annotation/freezed_annotation.dart';

part 'pool_order.freezed.dart';
part 'pool_order.g.dart';

/// An order no kurir has claimed. All a kurir may know before claiming it: no customer, no address.
@freezed
abstract class PoolOrder with _$PoolOrder {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PoolOrder({
    required String id,
    required String partnerName,
    required double deliveryFee,

    /// What claiming it takes from the kurir's balance.
    @Default(0) double amount,
  }) = _PoolOrder;

  factory PoolOrder.fromJson(Map<String, Object?> json) =>
      _$PoolOrderFromJson(json);
}
