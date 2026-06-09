import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/signing/signing_controller.dart';
import 'package:mapalus_partner/app/modules/signing/signing_state.dart';

/// Mapalus Partner sign-in — DS-widget rebuild (Iter 8), matching the consumer
/// signing idiom (MField / MButton / PinPickerWidget) with partner identity.
/// Controller API (requestOTP / verifyOTP / resetToIdle) untouched.
class SigningScreen extends ConsumerStatefulWidget {
  const SigningScreen({super.key});

  @override
  ConsumerState<SigningScreen> createState() => _SigningScreenState();
}

class _SigningScreenState extends ConsumerState<SigningScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _isOtpStep = false;
  String _sentPhone = '';

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _requestOTP() {
    FocusScope.of(context).unfocus();
    _sentPhone = _phoneCtrl.text.trim();
    ref.read(signingControllerProvider.notifier).requestOTP(_sentPhone);
  }

  void _verifyOTP(String code) {
    FocusScope.of(context).unfocus();
    ref.read(signingControllerProvider.notifier).verifyOTP(code);
  }

  void _backToPhone() {
    ref.read(signingControllerProvider.notifier).resetToIdle();
    _otpCtrl.clear();
    setState(() {
      _isOtpStep = false;
      _sentPhone = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signingControllerProvider);
    if (state is SigningStateOtpSent) {
      _isOtpStep = true;
    } else if (state is SigningStateIdle) {
      _isOtpStep = false;
    }

    final isLoading = state is SigningStateLoading;
    final errorText = state is SigningStateError ? state.message : null;

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: MAppBar(
        showBack: _isOtpStep,
        onBack: _isOtpStep ? _backToPhone : null,
        title: '',
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
          child: _isOtpStep
              ? _OtpStep(
                  controller: _otpCtrl,
                  phone: _sentPhone,
                  isLoading: isLoading,
                  errorText: errorText,
                  onCompleted: _verifyOTP,
                  onResend: _requestOTP,
                )
              : _PhoneStep(
                  controller: _phoneCtrl,
                  isLoading: isLoading,
                  errorText: errorText,
                  onSubmit: _requestOTP,
                ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56.w,
          height: 56.w,
          decoration: BoxDecoration(
            color: BaseColor.brandSoft,
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Icon(
            Icons.storefront_rounded,
            color: BaseColor.brand,
            size: 28.sp,
          ),
        ),
        SizedBox(height: 16.h),
      ],
    );
  }
}

class _PhoneStep extends StatefulWidget {
  const _PhoneStep({
    required this.controller,
    required this.isLoading,
    required this.errorText,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isLoading;
  final String? errorText;
  final VoidCallback onSubmit;

  @override
  State<_PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends State<_PhoneStep> {
  @override
  Widget build(BuildContext context) {
    final nat = widget.controller.text.phoneNationalDigits;
    final canSubmit =
        nat.length >= 9 && nat.length <= 14 && !widget.isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _BrandMark(),
        Text('Mapalus Partner', style: BaseTypography.displayMd),
        SizedBox(height: 8.h),
        Text(
          'Masuk dengan nomor terdaftar. Kami kirim kode OTP via SMS.',
          style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
        ),
        SizedBox(height: 32.h),
        MField(
          label: 'Nomor telepon',
          placeholder: '0812 3456 7890',
          controller: widget.controller,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.send,
          inputFormatters: const [IndonesianPhoneInputFormatter()],
          error: (widget.errorText?.isEmpty ?? true) ? null : widget.errorText,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => canSubmit ? widget.onSubmit() : null,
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
          loading: widget.isLoading,
          onPressed: canSubmit ? widget.onSubmit : null,
        ),
        SizedBox(height: 14.h),
        Text(
          'Hanya untuk mitra terdaftar Mapalus.',
          style: BaseTypography.caption.copyWith(color: BaseColor.inkLo),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _OtpStep extends StatelessWidget {
  const _OtpStep({
    required this.controller,
    required this.phone,
    required this.isLoading,
    required this.errorText,
    required this.onCompleted,
    required this.onResend,
  });

  final TextEditingController controller;
  final String phone;
  final bool isLoading;
  final String? errorText;
  final ValueChanged<String> onCompleted;
  final VoidCallback onResend;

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
                text: phone,
                style: BaseTypography.bodyStrong.copyWith(
                  color: BaseColor.inkHi,
                ),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        SizedBox(height: 36.h),
        if (isLoading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 24.h),
            child: const Center(
              child: CircularProgressIndicator(color: BaseColor.brand),
            ),
          )
        else
          PinPickerWidget(
            controller: controller,
            label: '',
            errorText: errorText ?? '',
            onCompletedPin: onCompleted,
          ),
        SizedBox(height: 24.h),
        Center(
          child: GestureDetector(
            onTap: isLoading ? null : onResend,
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
        MButton(
          label: 'Verifikasi',
          size: MButtonSize.lg,
          full: true,
          loading: isLoading,
          onPressed: isLoading
              ? null
              : () {
                  if (controller.text.length == 6) onCompleted(controller.text);
                },
        ),
      ],
    );
  }
}
