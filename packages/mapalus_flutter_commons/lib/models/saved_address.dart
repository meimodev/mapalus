import 'package:freezed_annotation/freezed_annotation.dart';

part 'saved_address.freezed.dart';
part 'saved_address.g.dart';

/// A consumer's saved delivery address in their Profil. Richer than the
/// order-time [Location]: it carries a [label] and an [isPrimary] (Utama) flag.
/// Persisted under `users/{documentId}/addresses/{id}`.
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
