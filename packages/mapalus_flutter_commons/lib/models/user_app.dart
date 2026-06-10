import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';

part 'user_app.freezed.dart';
part 'user_app.g.dart';

@freezed
abstract class UserApp with _$UserApp {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory UserApp({
    String? deviceInfo,
    String? fcmToken,
    required String documentId,
    @TimestampToDateTimeConverter() DateTime? lastActiveTimeStamp,
    required String name,
    String? partnerId,
    required String phone,
    required String uid,
    @Default('') String email,
    @Default('') String profileImage,
    @Default(0) int orderCount,
    @TimestampToDateTimeConverter() DateTime? createdAt,
    // Profil fields (R6). All nullable/defaulted so legacy Firestore docs and
    // the embedded `order_by` copy on orders keep parsing.
    @TimestampToDateTimeConverter() DateTime? dateOfBirth,
    String? gender,
    @Default(true) bool notifyOrders,
    @Default(true) bool notifyPromo,
    // Plain string, NOT the PaymentMethod enum (that serializes on orders,
    // CASH/TRANSFER only).
    String? preferredPaymentMethod,
  }) = _UserApp;

  factory UserApp.fromJson(Map<String, Object?> json) =>
      _$UserAppFromJson(json);
}
