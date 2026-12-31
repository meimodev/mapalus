import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';

part 'sign_in_state.freezed.dart';

/// What the sign-in screen should show.
enum SignInStep {
  /// Choose phone or Google.
  contact,

  /// Type the SMS code.
  code,

  /// New here: ask for a name, and after a Google login whether the number of the SIM is right. The
  /// partner app and the admin console may do something else at this point.
  register,

  /// Signed in, but the profile could not be read: offer [SignInController.retry].
  failed,
  done,
}

@freezed
abstract class SignInState with _$SignInState {
  const SignInState._();

  const factory SignInState({
    required Session session,
    @Default(SignInStep.contact) SignInStep step,
    @Default('') String phone,
    @Default(false) bool working,
    @Default('') String error,
  }) = _SignInState;

  bool get busy => working || session.status == SessionStatus.loading;
}
