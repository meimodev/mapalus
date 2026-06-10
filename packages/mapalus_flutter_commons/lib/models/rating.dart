import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';

part 'rating.freezed.dart';
part 'rating.g.dart';

@freezed
abstract class Rating with _$Rating {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Rating({
    required String id,
    required String orderId,
    required String userId,
    @Default('') String message,
    @Default(0) double rate,
    @Default(0) double driverRate,
    @Default(<String>[]) List<String> tags,
    @TimestampToDateTimeConverter() required DateTime createdAt,
    @Default('') String partnerId,
    // The kurir this driver rating aggregates onto. Empty on self-deliver
    // orders (no kurir). See CONTEXT.md "Driver rating".
    @Default('') String driverId,
  }) = _Rating;

  factory Rating.fromJson(Map<String, Object?> json) => _$RatingFromJson(json);
}
