import 'package:freezed_annotation/freezed_annotation.dart';

part 'signing_state.freezed.dart';

enum SigningStep { verifyNumber, otp, unregistered }

@freezed
abstract class SigningState with _$SigningState {
  const factory SigningState({
    @Default(SigningStep.verifyNumber) SigningStep step,
    @Default('') String errorText,
    @Default('') String phone,
    @Default(false) bool loading,
  }) = _SigningState;
}
