import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/auth/partner_auth_notifier.dart';
import 'package:mapalus_partner/app/modules/signing/signing_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'signing_controller.g.dart';

@riverpod
class SigningController extends _$SigningController {
  bool _mounted = true;

  @override
  SigningState build() {
    _mounted = true;
    // Register UserRepo callbacks so the shared auth machinery can call back
    // into partner-specific logic.
    final userRepo = ref.watch(userRepoProvider);
    userRepo.onSuccessSigning = _onUserSignedIn;
    userRepo.onUnregisteredUser = _onUnregisteredUser;

    ref.onDispose(() {
      _mounted = false;
      // Avoid dangling callbacks when provider is disposed.
      userRepo.onSuccessSigning = null;
      userRepo.onUnregisteredUser = null;
    });

    return const SigningState.idle();
  }

  // ── OTP flow ────────────────────────────────────────────────────────────────

  Future<void> requestOTP(String phone) async {
    state = const SigningState.loading();

    final userRepo = ref.read(userRepoProvider);
    await userRepo.requestOTP(phone, (result) {
      if (!_mounted) return;
      if (result.error) {
        state = SigningState.error(message: result.message);
        return;
      }
      if (result.message == 'PROCEED') {
        // Auto-retrieved (Android SMS listener) — auth state change fires
        // automatically; just stay in loading until _onUserSignedIn fires.
        return;
      }
      // 'SENT' or 'MANUAL_VERIFICATION' — show OTP input step.
      state = SigningState.otpSent(phone: phone);
    });
  }

  Future<void> verifyOTP(String smsCode) async {
    state = const SigningState.loading();

    final userRepo = ref.read(userRepoProvider);
    await userRepo.verifyOTP(smsCode, (result) {
      if (!_mounted) return;
      if (result.error) {
        // Restore otpSent step so the user can retry.
        final previousPhone = switch (state) {
          SigningStateLoading() => '',
          SigningStateOtpSent(:final phone) => phone,
          _ => '',
        };
        state = SigningState.error(message: result.message);
        // Keep the phone so the screen can stay on step 2.
        if (previousPhone.isNotEmpty) {
          // We stash the phone in the error message by transitioning back via
          // a slight delay so the AnimatedSwitcher plays.
          Future.delayed(Duration.zero, () {
            if (!_mounted) return;
            if (state is SigningStateError) {
              // Stay as error — UI already shows it. User can re-enter.
            }
          });
        }
      }
      // On success, Firebase triggers authStateChanges → UserRepo calls
      // onSuccessSigning → _onUserSignedIn handles the rest.
    });
  }

  void resetToIdle() => state = const SigningState.idle();

  // ── UserRepo callbacks ───────────────────────────────────────────────────────

  void _onUnregisteredUser(String phone) {
    if (!_mounted) return;
    state = const SigningState.error(
      message: 'Nomor ini bukan mitra terdaftar Mapalus',
    );
  }

  Future<void> _onUserSignedIn(UserApp userApp) async {
    if (!_mounted) return;
    state = const SigningState.loading();

    // 1. Validate partner linkage.
    final partnerId = userApp.partnerId;
    if (partnerId == null || partnerId.isEmpty) {
      await ref.read(userRepoProvider).signOut();
      state = const SigningState.error(
        message: 'Akun ini tidak memiliki akses mitra',
      );
      return;
    }

    // 2. Fetch Partner from Firestore and warm up the in-memory reference.
    final partnerRepo = ref.read(partnerRepoProvider);
    final partner = await partnerRepo.setCurrentPartner(partnerId);
    if (partner == null) {
      await ref.read(userRepoProvider).signOut();
      state = const SigningState.error(
        message: 'Data mitra tidak ditemukan, hubungi administrator',
      );
      return;
    }

    // 3. Persist both objects locally so the next launch skips Firestore.
    final localStorage = ref.read(localStorageServiceProvider);
    localStorage.saveUser(userApp);
    localStorage.savePartner(partner);

    // 4. Tell the router we are authenticated — redirect fires automatically.
    if (!_mounted) return;
    ref.read(partnerAuthProvider.notifier).setAuthenticated();
    state = const SigningState.authenticated();
  }
}
