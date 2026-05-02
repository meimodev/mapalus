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
    await _loading(true);
    Validator.resetErrorCounter();

    final errorText = Validator(
      value: state.phone,
      name: 'Nomor Handphone',
    ).notEmptyOrZero().mustStartsWith('0').validate();

    if (Validator.hasError()) {
      state = state.copyWith(errorText: errorText);
      await _loading(false);
      return;
    }

    await userRepo.requestOTP(
      state.phone,
      (result) async {
        if (result.error) {
          state = state.copyWith(errorText: result.message);
          await _loading(false);
          return;
        }
        if (result.message.contains('MANUAL_VERIFICATION')) {
          state = state.copyWith(
            step: SigningStep.otp,
            errorText: '',
          );
          await _loading(false);
        }
      },
    );
  }

  void onChangedPhone(String value) {
    state = state.copyWith(phone: value);
  }

  void onCompletedPin(String otp) async {
    final userRepo = ref.read(userRepoProvider);
    await _loading(true);
    await userRepo.verifyOTP(
      otp,
      (result) async {
        if (result.error) {
          state = state.copyWith(errorText: result.message);
          await _loading(false);
          return;
        }
      },
    );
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
