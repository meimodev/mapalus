import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'signing_controller.dart';
import 'signing_state.dart';

class SigningScreen extends ConsumerStatefulWidget {
  const SigningScreen({super.key});

  @override
  ConsumerState<SigningScreen> createState() => _SigningScreenState();
}

class _SigningScreenState extends ConsumerState<SigningScreen> {
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signingProvider);
    final notifier = ref.read(signingProvider.notifier);

    // Resume the pending intent: once auth lands, pop back to the gate caller
    // (see login_gate.requireLogin / ADR-0003).
    ref.listen(currentUserProvider, (_, next) {
      if (next != null && context.canPop()) context.pop();
    });

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(showBack: true, title: ''),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
          child: switch (state.step) {
            SigningStep.verifyNumber => _PhoneStep(
              controller: _phoneCtrl,
              state: state,
              onChanged: notifier.onChangedPhone,
              onSubmit: notifier.onPressedSignIn,
            ),
            SigningStep.otp => _OtpStep(
              controller: _otpCtrl,
              state: state,
              onCompleted: notifier.onCompletedPin,
              onResend: notifier.onPressedSignIn,
            ),
            SigningStep.unregistered => _NameStep(
              controller: _nameCtrl,
              state: state,
              onSubmit: () => notifier.onPressedRegister(_nameCtrl.text.trim()),
            ),
          },
        ),
      ),
    );
  }
}

class _PhoneStep extends StatelessWidget {
  const _PhoneStep({
    required this.controller,
    required this.state,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final SigningState state;
  final ValueChanged<String> onChanged;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Masuk ke Mapalus', style: BaseTypography.displayMd),
        SizedBox(height: 8.h),
        Text(
          'Masukkan nomor telepon kamu, kami akan kirim kode OTP via SMS.',
          style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
        ),
        SizedBox(height: 32.h),
        MField(
          label: 'Nomor telepon',
          placeholder: '812 3456 7890',
          controller: controller,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.send,
          inputFormatters: const [IndonesianPhoneInputFormatter()],
          error: state.errorText.isEmpty ? null : state.errorText,
          onChanged: onChanged,
          leading: Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🇮🇩', style: TextStyle(fontSize: 16.sp)),
                SizedBox(width: 6.w),
                Text(
                  '+62',
                  style: BaseTypography.bodyMedium.copyWith(
                    color: BaseColor.inkHi,
                  ),
                ),
                SizedBox(width: 8.w),
                Container(width: 1, height: 18.h, color: BaseColor.border),
              ],
            ),
          ),
        ),
        const Spacer(),
        MButton(
          label: 'Kirim kode OTP',
          size: MButtonSize.lg,
          full: true,
          loading: state.loading,
          onPressed:
              (!state.loading &&
                  state.phone.phoneNationalDigits.length >= 9 &&
                  state.phone.phoneNationalDigits.length <= 14)
              ? onSubmit
              : null,
        ),
        SizedBox(height: 14.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Text.rich(
            TextSpan(
              style: BaseTypography.caption.copyWith(
                fontSize: 11.sp,
                color: BaseColor.inkLo,
                height: 16 / 11,
              ),
              children: const [
                TextSpan(text: 'Dengan melanjutkan, kamu menyetujui '),
                TextSpan(
                  text: 'Syarat Layanan',
                  style: TextStyle(
                    color: BaseColor.brand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(text: ' dan '),
                TextSpan(
                  text: 'Kebijakan Privasi',
                  style: TextStyle(
                    color: BaseColor.brand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(text: ' Mapalus.'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _OtpStep extends StatelessWidget {
  const _OtpStep({
    required this.controller,
    required this.state,
    required this.onCompleted,
    required this.onResend,
  });

  final TextEditingController controller;
  final SigningState state;
  final ValueChanged<String> onCompleted;
  final Future<void> Function() onResend;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Masukkan kode OTP', style: BaseTypography.displayMd),
        SizedBox(height: 8.h),
        Text.rich(
          TextSpan(
            style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
            children: [
              const TextSpan(text: 'Kode 6 digit telah dikirim ke '),
              TextSpan(
                text: state.phone,
                style: BaseTypography.bodyStrong.copyWith(
                  color: BaseColor.inkHi,
                ),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        SizedBox(height: 36.h),
        PinPickerWidget(
          controller: controller,
          label: '',
          errorText: state.errorText,
          onCompletedPin: onCompleted,
        ),
        SizedBox(height: 24.h),
        Center(
          child: GestureDetector(
            onTap: state.loading ? null : onResend,
            behavior: HitTestBehavior.opaque,
            child: Text.rich(
              TextSpan(
                style: BaseTypography.caption.copyWith(
                  color: BaseColor.inkLo,
                  fontSize: 13.sp,
                ),
                children: [
                  const TextSpan(text: 'Tidak terima kode? '),
                  TextSpan(
                    text: 'Kirim ulang',
                    style: BaseTypography.bodyStrong.copyWith(
                      color: BaseColor.brand,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        // Gate the button on a complete 6-digit code so tapping it can never
        // dead-end silently; PinPickerWidget still auto-fires onCompletedPin.
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final complete = value.text.length == 6;
            return MButton(
              label: 'Verifikasi',
              size: MButtonSize.lg,
              full: true,
              loading: state.loading,
              onPressed: (state.loading || !complete)
                  ? null
                  : () => onCompleted(value.text),
            );
          },
        ),
      ],
    );
  }
}

class _NameStep extends StatelessWidget {
  const _NameStep({
    required this.controller,
    required this.state,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final SigningState state;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hampir selesai', style: BaseTypography.displayMd),
        SizedBox(height: 8.h),
        Text(
          'Masukkan nama untuk mempermudah pengantaran ke kamu.',
          style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
        ),
        SizedBox(height: 32.h),
        MField(
          label: 'Nama',
          placeholder: 'Nama lengkap',
          controller: controller,
          textInputAction: TextInputAction.done,
          error: state.errorText.isEmpty ? null : state.errorText,
        ),
        const Spacer(),
        MButton(
          label: 'Daftar & Masuk',
          size: MButtonSize.lg,
          full: true,
          loading: state.loading,
          onPressed: state.loading ? null : onSubmit,
        ),
      ],
    );
  }
}
