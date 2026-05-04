import 'package:freezed_annotation/freezed_annotation.dart';

part 'announcement.freezed.dart';
part 'announcement.g.dart';

@freezed
abstract class Announcement with _$Announcement {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Announcement({
    @Default('') String title,
    @Default('') String description,
    @Default('') String imageUrl,
    @Default(false) bool activated,
  }) = _Announcement;

  factory Announcement.fromJson(Map<String, Object?> json) =>
      _$AnnouncementFromJson(json);

  /// Backward-compatible factory for existing code using `fromMap`.
  // ignore: invalid_annotation_target
  factory Announcement.fromMap(Map<String, dynamic> data) =>
      Announcement.fromJson(data.cast<String, Object?>());
}
