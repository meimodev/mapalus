import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_notification_request.freezed.dart';

@freezed
abstract class PostNotificationRequest with _$PostNotificationRequest {
  const factory PostNotificationRequest({
    required String body,
    required String title,

    /// Can be String topic or fcmToken
    required String destination,

    /// Extra key/value data forwarded into the FCM message `data` payload
    /// (e.g. `order_id`, `type`) so the receiving app can deep-link on tap.
    @Default({}) Map<String, String> data,
  }) = _PostNotificationRequest;
}
