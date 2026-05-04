import 'package:freezed_annotation/freezed_annotation.dart';

part 'users_info.freezed.dart';
part 'users_info.g.dart';

@freezed
abstract class UsersInfo with _$UsersInfo {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory UsersInfo({
    @JsonKey(name: 'verified_count') @Default(0) int verifiedAccountCount,
    @JsonKey(name: 'had_order') @Default(0) int hadOrderCount,
    @JsonKey(name: 'last_query') @Default('') String lastQuery,
  }) = _UsersInfo;

  factory UsersInfo.fromJson(Map<String, Object?> json) =>
      _$UsersInfoFromJson(json);

  /// Backward-compatible factory for existing code using `fromMap`.
  // ignore: invalid_annotation_target
  factory UsersInfo.fromMap(Map<String, dynamic> data) =>
      UsersInfo.fromJson(data.cast<String, Object?>());
}
