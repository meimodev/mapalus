import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/location.dart';

part 'saved_address.freezed.dart';
part 'saved_address.g.dart';

/// A consumer's saved delivery address in their Profil. Richer than the
/// order-time [Location]: it carries a [label] and an [isPrimary] (Utama) flag.
@freezed
abstract class SavedAddress with _$SavedAddress {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory SavedAddress({
    required String id,
    required String label,
    required String address,
    @Default('') String detail,
    @Default(false) bool isPrimary,
    double? lat,
    double? lng,
  }) = _SavedAddress;

  factory SavedAddress.fromJson(Map<String, Object?> json) =>
      _$SavedAddressFromJson(json);
}

extension XSavedAddress on SavedAddress {
  /// Where an order to this address goes. Null without a map point, which the ongkir needs.
  Location? get location => switch ((lat, lng)) {
    (final lat?, final lng?) => Location(
      latitude: lat,
      longitude: lng,
      place: address,
      detail: detail,
    ),
    _ => null,
  };
}
