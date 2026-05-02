import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/signing/signing_controller.dart';
import 'package:mapalus_partner/app/modules/signing/signing_state.dart';

class SigningScreen extends ConsumerWidget {
  const SigningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(signingControllerProvider);
    final state = asyncState.valueOrNull;
    final notifier = ref.read(signingControllerProvider.notifier);

    return ScreenWrapper(
      backgroundColor: BaseColor.primary3,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: BaseSize.w24,
              vertical: BaseSize.h24,
            ),
            decoration: BoxDecoration(
              color: BaseColor.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(BaseSize.radiusMd),
              ),
            ),
            child: LoadingWrapper(
              addedWidget: Text(
                "Tunggu sebentar yaa, Loading mungkin agak lama",
                style: BaseTypography.bodyMedium,
              ),
              loading: state?.loading ?? true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  state?.signingState != SigningState.verifyNumber
                      ? const SizedBox()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            InputWidget.text(
                              label: "Masuk dengan akun mapalus anda",
                              hint: "Nomor Hand Phone",
                              currentInputValue: state?.phone,
                              textInputType: TextInputType.phone,
                              backgroundColor: BaseColor.editable,
                              borderColor: BaseColor.accent,
                              errorText: state?.errorText,
                              onChanged: notifier.onChangedPhone,
                            ),
                            Gap.h24,
                            ButtonWidget(
                              text: "Masuk",
                              onPressed: notifier.onPressedSignIn,
                            ),
                          ],
                        ),
                  state?.signingState != SigningState.otp
                      ? const SizedBox()
                      : PinPickerWidget(
                          controller: notifier.pinController,
                          label:
                              'OTP telah terkirim di ${state?.phone}',
                          errorText: state?.errorText,
                          onCompletedPin: notifier.onCompletedPin,
                        ),
                  state?.signingState != SigningState.unregistered
                      ? const SizedBox()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              "Maaf, Akun anda tidak terdaftar dengan partner kami",
                              style: BaseTypography.headlineMedium.toBold,
                              textAlign: TextAlign.center,
                            ),
                            Gap.h12,
                            Text(
                              "Kami tidak menemukan akun dengan nomor telpon "
                              "${state?.phone.phoneCleanUseZero ?? ''}, "
                              "terhubung dengan salah satu partner kami.\n"
                              "Silahkan hubungi call center kami jika anda berpikir "
                              "ini adalah adalah kesalahan sistem",
                              style: BaseTypography.bodySmall.toSecondary,
                              textAlign: TextAlign.center,
                            ),
                            Gap.h24,
                            const ButtonWidget(
                              text: "Kembali",
                              onPressed: SystemNavigator.pop,
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
