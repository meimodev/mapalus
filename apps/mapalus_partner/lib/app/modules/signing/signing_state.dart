import 'package:freezed_annotation/freezed_annotation.dart';

part 'signing_state.freezed.dart';

enum SigningState { verifyNumber, otp, unregistered }

@freezed
abstract class SigningScreenState with _$SigningScreenState {
  const factory SigningScreenState({
    @Default(true) bool loading,
    @Default('') String errorText,
    @Default('') String phone,
    SigningState? signingState,
  }) = _SigningScreenState;
}
