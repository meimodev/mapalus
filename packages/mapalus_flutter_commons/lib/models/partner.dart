import 'package:freezed_annotation/freezed_annotation.dart';

import '../shared/utils.dart';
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
    @Default('') String openHour,
    @Default('') String closeHour,
    Location? location,
    @Default('') String description,
    @Default('') String phone,
    @Default('') String category,
    @Default(true) bool isActive,
    @Default(0) double rating,
  }) = _Partner;

  factory Partner.fromJson(Map<String, Object?> json) =>
      _$PartnerFromJson(json);
}

extension XPartner on Partner {
  /// Kilometres in a straight line, as the ongkir counts them. Null without a map point:
  /// (0,0) means it was never set (ADR-0010).
  double? distanceKmTo(Location point) => switch (location) {
    null || Location(latitude: 0, longitude: 0) => null,
    final from => Utils.calculateDistance(
      originLatitude: from.latitude,
      originLongitude: from.longitude,
      destinationLatitude: point.latitude,
      destinationLongitude: point.longitude,
    ),
  };
}
