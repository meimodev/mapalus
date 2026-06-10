import 'package:mapalus/app/modules/signing/signing_state.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'signing_controller.g.dart';

@riverpod
class SigningNotifier extends _$SigningNotifier {
  @override
  SigningState build() {
    ref.onDispose(() {
      // Text controllers are disposed by UI
    });

    initSigningCallback();
    return const SigningState();
  }

  void initSigningCallback() {
    final userRepo = ref.read(userRepoProvider);
    userRepo.onSuccessSigning = (user) async {
      // Will be replaced by go_router pop
    };

    userRepo.onUnregisteredUser = (user) async {
      await _loading(true);
      state = state.copyWith(step: SigningStep.unregistered);
      await _loading(false);
    };
  }

  Future<void> onPressedSignIn() async {
    final userRepo = ref.read(userRepoProvider);

    // Single source of truth: same rule the button gate reads (see
    // string_extensions.isValidIdMobileNational). Submit is the real guard —
    // a length-enabled button does not guarantee a valid shape.
    if (!state.phone.isValidIdMobileNational) {
      state = state.copyWith(errorText: 'Nomor harus dimulai dengan 8');
      return;
    }

    await _loading(true);

    await userRepo.requestOTP(state.phone, (result) async {
      if (result.error) {
        state = state.copyWith(errorText: result.message);
        await _loading(false);
        return;
      }
      if (result.message.contains('MANUAL_VERIFICATION')) {
        state = state.copyWith(step: SigningStep.otp, errorText: '');
        await _loading(false);
      }
    });
  }

  void onChangedPhone(String value) {
    // Eager shape error: only once the number is long enough to judge (≥9
    // national digits) and the first digit isn't `8`. Otherwise clear, so the
    // error never nags mid-typing.
    final national = value.phoneNationalDigits;
    final showShapeError = national.length >= 9 && !national.startsWith('8');
    state = state.copyWith(
      phone: value,
      errorText: showShapeError ? 'Nomor harus dimulai dengan 8' : '',
    );
  }

  // Guards against a double verify: PinPickerWidget auto-fires at the 6th
  // digit and the user can also tap Verifikasi. The 300ms _loading delay isn't
  // synchronous enough to gate the button, so track the in-flight call here —
  // a second submit with the now-consumed credential fails as session-expired.
  bool _verifying = false;

  void onCompletedPin(String otp) async {
    if (_verifying) return;
    _verifying = true;
    final userRepo = ref.read(userRepoProvider);
    await _loading(true);
    try {
      await userRepo.verifyOTP(otp, (result) async {
        if (result.error) {
          state = state.copyWith(errorText: result.message);
          await _loading(false);
        }
      });
    } finally {
      _verifying = false;
    }
  }

  void onPressedRegister(String name) async {
    final userRepo = ref.read(userRepoProvider);
    await _loading(true);

    Validator.resetErrorCounter();

    final errorText = Validator(
      value: name,
      name: 'Nama',
    ).notEmptyOrZero().notLessThan(3).validate();

    if (Validator.hasError()) {
      state = state.copyWith(errorText: errorText);
      await _loading(false);
      return;
    }

    await userRepo.registerUser(name: name.capitalizeByWord);
    await _loading(false);
  }

  Future<void> _loading(bool value) async {
    if (state.loading == value) return;
    await Future.delayed(const Duration(milliseconds: 300));
    state = state.copyWith(loading: value);
  }
}
