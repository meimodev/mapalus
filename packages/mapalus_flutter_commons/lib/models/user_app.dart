import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';

part 'user_app.freezed.dart';
part 'user_app.g.dart';

@freezed
abstract class UserApp with _$UserApp {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory UserApp({
    /// The Firebase uid. Empty on orders whose consumer deleted their account.
    required String id,
    required String name,
    String? partnerId,
    required String phone,
    @Default('') String email,
    @Default('') String profileImage,
    @TimestampToDateTimeConverter() DateTime? createdAt,
    // Nullable/defaulted because `order_by` on orders holds only id, name and phone.
    @DateOnlyConverter() DateTime? dateOfBirth,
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
