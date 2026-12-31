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

  Future<void> signInWithGoogle() => _run(_auth.signInWithGoogle);

  Future<void> register(String name, {String phone = ''}) =>
      _run(() => _users.register(name: name, phone: phone));

  Future<void> retry() => _run(_users.reload);

  /// Back to choosing phone or Google, signing out if needed.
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
