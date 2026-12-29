import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/sign_in_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'sign_in_state.dart';

part 'sign_in_controller.g.dart';

/// The one sign-in flow for all three apps; each app draws its own screen from [SignInState.step].
@riverpod
class SignInController extends _$SignInController {
  AuthRepo get _auth => ref.read(authRepoProvider);
  UserRepo get _users => ref.read(userRepoProvider);

  @override
  SignInState build() {
    ref.listen(
      currentSessionProvider,
      (_, session) => state = _follow(state, session),
    );
    final session = ref.read(currentSessionProvider);
    return _follow(SignInState(session: session), session);
  }

  SignInState _follow(SignInState state, Session session) => state.copyWith(
    session: session,
    error: session.error?.message ?? state.error,
    step: switch (session.status) {
      SessionStatus.loading => state.step,
      SessionStatus.guest =>
        state.step == SignInStep.code ? SignInStep.code : SignInStep.contact,
      SessionStatus.verifyEmail => SignInStep.verifyEmail,
      SessionStatus.register => SignInStep.register,
      SessionStatus.failed => SignInStep.failed,
      SessionStatus.signedIn => SignInStep.done,
    },
  );

  /// Also resends the code.
  Future<void> sendCode(String phone) => _run(() async {
    if (!phone.isValidIdMobileNational) {
      throw const AppException('invalid-phone-number');
    }
    await _auth.sendCode(phone);
    // Android may have read the code already, and then the session is ahead of us.
    if (ref.mounted && state.session.status == SessionStatus.guest) {
      state = state.copyWith(phone: phone, step: SignInStep.code);
    }
  });

  Future<void> confirmCode(String code) => _run(() => _auth.confirmCode(code));

  Future<void> signInWithEmail(String email, String password) =>
      _run(() => _auth.signInWithEmail(email, password));

  Future<void> signUpWithEmail(String email, String password) =>
      _run(() => _auth.signUpWithEmail(email, password));

  /// The admin console's only way in.
  Future<void> signInWithGoogle() => _run(_auth.signInWithGoogle);

  /// True if the mail was sent.
  Future<bool> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordReset(email));

  Future<bool> resendVerification() => _run(_auth.sendEmailVerification);

  /// After the user says they opened the link.
  Future<void> checkEmail() => _run(() async {
    if (!await _auth.checkEmailVerified()) {
      throw const AppException('contact_not_verified');
    }
    await _users.reload();
  });

  Future<void> register(String name, {String phone = ''}) => _run(() async {
    final verified = state.session.account?.phone ?? '';
    // Merchants and couriers call this number, so an email login must give one.
    if (verified.isEmpty && !phone.isValidIdMobileNational) {
      throw const AppException('invalid-phone-number');
    }
    await _users.register(name: name, phone: phone);
  });

  Future<void> retry() => _run(_users.reload);

  /// When switching between phone and email, so one's error does not show at the other.
  void clearError() => state = state.copyWith(error: '');

  /// Back to choosing a phone or email, signing out if needed.
  Future<void> startOver() => _run(() async {
    if (_auth.account != null) await _auth.signOut();
    if (ref.mounted) {
      state = state.copyWith(step: SignInStep.contact, phone: '');
    }
  });

  Future<bool> _run(Future<void> Function() body) async {
    if (state.working) return false;
    state = state.copyWith(working: true, error: '');
    try {
      await body();
      return true;
    } catch (e) {
      if (ref.mounted) state = state.copyWith(error: AppException.messageOf(e));
      return false;
    } finally {
      if (ref.mounted) state = state.copyWith(working: false);
    }
  }
}
