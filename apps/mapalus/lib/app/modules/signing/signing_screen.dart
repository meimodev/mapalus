import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'signing_controller.dart';
import 'signing_state.dart';

class SigningScreen extends ConsumerStatefulWidget {
  const SigningScreen({super.key});

  @override
  ConsumerState<SigningScreen> createState() => _SigningScreenState();
}

class _SigningScreenState extends ConsumerState<SigningScreen> {
  final tecPin = TextEditingController();
  final tecName = TextEditingController();

  @override
  void dispose() {
    tecPin.dispose();
    tecName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signing = ref.watch(signingNotifierProvider);

    return ScreenWrapper(
      backgroundColor: BaseColor.accent,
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
                'Tunggu sebentar yaa, sedang memuat ...',
                style: BaseTypography.bodyMedium,
              ),
              loading: signing.loading,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (signing.step != SigningStep.verifyNumber)
                    const SizedBox()
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InputWidget.text(
                          label: 'Cukup masuk dengan nomor HP aktif',
                          hint: 'Nomor Hand Phone',
                          currentInputValue: signing.phone,
                          textInputType: TextInputType.phone,
                          backgroundColor: BaseColor.editable,
                          borderColor: BaseColor.accent,
                          errorText: signing.errorText,
                          onChanged: (v) =>
                              ref.read(signingNotifierProvider.notifier).onChangedPhone(v),
                        ),
                        Gap.h24,
                        ButtonWidget(
                          text: 'Masuk',
                          onPressed: () =>
                              ref.read(signingNotifierProvider.notifier).onPressedSignIn(),
                        ),
                      ],
                    ),
                  if (signing.step != SigningStep.otp)
                    const SizedBox()
                  else
                    PinPickerWidget(
                      controller: tecPin,
                      label: 'OTP telah terkirim di ${signing.phone}',
                      errorText: signing.errorText,
                      onCompletedPin: (otp) =>
                          ref.read(signingNotifierProvider.notifier).onCompletedPin(otp),
                    ),
                  if (signing.step != SigningStep.unregistered)
                    const SizedBox()
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InputWidget.text(
                          label: 'Masukkan nama untuk mempermudah pengantaran',
                          hint: 'Nama',
                          controller: tecName,
                          backgroundColor: BaseColor.editable,
                          borderColor: BaseColor.accent,
                          errorText: signing.errorText,
                        ),
                        Gap.h24,
                        ButtonWidget(
                          text: 'Daftar & Masuk',
                          backgroundColor: BaseColor.accent,
                          textColor: BaseColor.primary3,
                          onPressed: () =>
                              ref.read(signingNotifierProvider.notifier).onPressedRegister(tecName.text.trim()),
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
