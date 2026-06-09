import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/shared/extensions/extensions.dart';

part 'delivery_modifiers.freezed.dart';

part 'delivery_modifiers.g.dart';

@freezed
abstract class DeliveryModifiers with _$DeliveryModifiers {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory DeliveryModifiers({
    @Default(0) double distancePrice,
    @Default(0) double distanceUnit,
    @Default(0) double weightPrice,
    @Default(0) double weightUnit,
  }) = _DeliveryModifiers;

  factory DeliveryModifiers.fromJson(Map<String, Object?> json) =>
      _$DeliveryModifiersFromJson(json);
}

extension XDeliveryModifiers on DeliveryModifiers {
  /// Pure delivery-fee formula: distance buckets × distancePrice plus weight
  /// (kg) buckets × weightPrice. The single source of the ongkir number, shared
  /// by the order repo and the order-summary derived getters so the fee can
  /// never drift between "stored" and "displayed".
  double feeFor({required double distanceKm, required double weightGram}) {
    final fixedDistance = distanceKm.toUnitMultiplicationOf(distanceUnit);
    final fixedWeight = (weightGram / 1000).toUnitMultiplicationOf(weightUnit);
    return fixedDistance * distancePrice + fixedWeight * weightPrice;
  }
}
