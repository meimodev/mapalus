import 'package:freezed_annotation/freezed_annotation.dart';

part 'signing_state.freezed.dart';

@freezed
sealed class SigningState with _$SigningState {
  /// Nothing happening — initial state
  const factory SigningState.idle() = SigningStateIdle;

  /// A network request is in flight
  const factory SigningState.loading() = SigningStateLoading;

  /// OTP code has been sent to the phone number
  const factory SigningState.otpSent({required String phone}) =
      SigningStateOtpSent;

  /// Something went wrong (displayed as an error banner)
  const factory SigningState.error({required String message}) =
      SigningStateError;

  /// Sign-in fully succeeded — router redirect will navigate to home
  const factory SigningState.authenticated() = SigningStateAuthenticated;
}
