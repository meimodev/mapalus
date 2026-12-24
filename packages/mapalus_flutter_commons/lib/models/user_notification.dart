import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';

part 'user_notification.freezed.dart';
part 'user_notification.g.dart';

enum NotificationType {
  @JsonValue('order_update')
  orderUpdate,
  @JsonValue('promo')
  promo,
  @JsonValue('system')
  system,
}

@freezed
abstract class UserNotification with _$UserNotification {
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory UserNotification({
    required String id,
    required String title,
    required String body,
    // ignore: invalid_annotation_target
    @JsonKey(name: 'created_at')
    @TimestampToDateTimeConverter()
    required DateTime timestamp,
    @Default(NotificationType.system) NotificationType type,
    @Default({}) Map<String, dynamic> payload,
    @Default(false) bool isRead,
    @Default('') String userId,
  }) = _UserNotification;

  factory UserNotification.fromJson(Map<String, Object?> json) =>
      _$UserNotificationFromJson(json);
}
