import 'package:flutter/cupertino.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_partner/app/modules/signing/signing_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'signing_controller.g.dart';

@riverpod
class SigningController extends _$SigningController {
  final pinController = TextEditingController();

  @override
  Future<SigningScreenState> build() async {
    final userRepo = ref.read(userRepoProvider);

    await _loading(true);
    initSigningCallback(userRepo);
    await _loading(false);

    return const SigningScreenState(signingState: SigningState.verifyNumber);
  }

  void initSigningCallback(UserRepo userRepo) {
    userRepo.onSuccessSigning = (user) async {
      await _loading(true);

      if ((user.partnerId ?? "").isEmpty) {
        state = AsyncData(state.requireValue.copyWith(signingState: SigningState.unregistered));
        await userRepo.signOut();
        await _loading(false);
        return;
      }
    };

    userRepo.onUnregisteredUser = (user) async {
      await _loading(true);
      state = AsyncData(state.requireValue.copyWith(signingState: SigningState.unregistered));
      await userRepo.signOut();
      await _loading(false);
    };
  }

  Future<void> onPressedSignIn() async {
    final userRepo = ref.read(userRepoProvider);

    await _loading(true);
    Validator.resetErrorCounter();

    final phone = state.requireValue.phone;
    final errorText = Validator(
      value: phone,
      name: "Nomor Handphone",
    ).notEmptyOrZero().mustStartsWith("0").validate();

    if (Validator.hasError()) {
      state = AsyncData(state.requireValue.copyWith(errorText: errorText));
      await _loading(false);
      return;
    }

    await userRepo.requestOTP(
      phone,
      (result) async {
        if (result.error) {
          state = AsyncData(state.requireValue.copyWith(errorText: result.message));
          pinController.text = "";
          await _loading(false);
          return;
        }
        if (result.message.contains("MANUAL_VERIFICATION")) {
          state = AsyncData(state.requireValue.copyWith(
            signingState: SigningState.otp,
            errorText: '',
          ));
          await _loading(false);
        }
      },
    );
  }

  void onChangedPhone(String value) {
    state = AsyncData(state.requireValue.copyWith(phone: value));
  }

  void onCompletedPin(String otp) async {
    final userRepo = ref.read(userRepoProvider);

    await _loading(true);
    await userRepo.verifyOTP(
      otp,
      (result) async {
        if (result.error) {
          state = AsyncData(state.requireValue.copyWith(errorText: result.message));
          pinController.text = "";
          await _loading(false);
          return;
        }
      },
    );
  }

  Future<void> _loading(bool value) async {
    if (state.requireValue.loading == value) return;
    await Future.delayed(const Duration(milliseconds: 300));
    state = AsyncData(state.requireValue.copyWith(loading: value));
  }
}
