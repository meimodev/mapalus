import 'package:freezed_annotation/freezed_annotation.dart';

import 'models.dart';

part 'partner.freezed.dart';
part 'partner.g.dart';

@freezed
abstract class Partner with _$Partner {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Partner({
    required String id,
    required String name,
    @Default('') String image,
    @Default('') String fcmToken,
    @Default('') String openHour,
    @Default('') String closeHour,
    @TimestampToDateTimeConverter() required DateTime lastActiveTimeStamp,
    Location? location,
    @Default('') String description,
    @Default('') String phone,
    @Default('') String category,
    @Default(true) bool isActive,
    @Default(0) double rating,
    @Default(0) int totalOrders,
  }) = _Partner;

  factory Partner.fromJson(Map<String, Object?> json) =>
      _$PartnerFromJson(json);
}
