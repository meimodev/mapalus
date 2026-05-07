import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/signing/signing_controller.dart';
import 'package:mapalus_partner/app/modules/signing/signing_state.dart';

class SigningScreen extends ConsumerStatefulWidget {
  const SigningScreen({super.key});

  @override
  ConsumerState<SigningScreen> createState() => _SigningScreenState();
}

class _SigningScreenState extends ConsumerState<SigningScreen> {
  final _phoneController = TextEditingController();
  String _otpCode = '';
  String? _sentPhone;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _requestOTP() {
    FocusScope.of(context).unfocus();
    final phone = _phoneController.text.trim();
    _sentPhone = phone;
    ref.read(signingControllerProvider.notifier).requestOTP(phone);
  }

  void _verifyOTP() {
    FocusScope.of(context).unfocus();
    ref.read(signingControllerProvider.notifier).verifyOTP(_otpCode);
  }

  void _goBackToPhone() {
    ref.read(signingControllerProvider.notifier).resetToIdle();
    setState(() {
      _otpCode = '';
      _sentPhone = null;
    });
  }

  bool _isOtpStep = false;

  @override
  Widget build(BuildContext context) {
    final signingState = ref.watch(signingControllerProvider);

    if (signingState is SigningStateOtpSent) {
      _isOtpStep = true;
    } else if (signingState is SigningStateIdle) {
      _isOtpStep = false;
    }

    final isLoading = signingState is SigningStateLoading;
    final isOtpStep = _isOtpStep;
    final errorMessage = signingState is SigningStateError
        ? signingState.message
        : null;

    return ScreenWrapper(
      backgroundColor: BaseColor.accent,
      child: Stack(
        children: [
          // ── Decorative top area ────────────────────────────────────────
          Positioned(
            top: BaseSize.h48,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Container(
                  width: BaseSize.w64,
                  height: BaseSize.w64,
                  decoration: BoxDecoration(
                    color: BaseColor.background.withAlpha(40),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.store_rounded,
                    color: BaseColor.background,
                    size: 32,
                  ),
                ),
                Gap.h12,
                Text(
                  'Mapalus Partner',
                  style: BaseTypography.display.copyWith(
                    color: BaseColor.background,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Gap.h4,
                Text(
                  'Platform mitra Mapalus',
                  style: BaseTypography.small.copyWith(
                    color: BaseColor.background.withAlpha(180),
                  ),
                ),
              ],
            ),
          ),

          // ── Bottom card ────────────────────────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, anim) => SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0.08, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                    ),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: isOtpStep
                  ? _OtpStep(
                      key: const ValueKey('otp'),
                      phone: _sentPhone ?? '',
                      isLoading: isLoading,
                      errorMessage: errorMessage,
                      onCompleted: (v) {
                        _otpCode = v;
                        _verifyOTP();
                      },
                      onBack: _goBackToPhone,
                    )
                  : _PhoneStep(
                      key: const ValueKey('phone'),
                      controller: _phoneController,
                      isLoading: isLoading,
                      errorMessage: errorMessage,
                      onSubmit: _requestOTP,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 1: phone input ───────────────────────────────────────────────────────

class _PhoneStep extends ConsumerStatefulWidget {
  const _PhoneStep({
    super.key,
    required this.controller,
    required this.isLoading,
    required this.errorMessage,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  ConsumerState<_PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends ConsumerState<_PhoneStep> {
  @override
  Widget build(BuildContext context) {
    return _CardWrapper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Selamat Datang',
            style: BaseTypography.display,
            textAlign: TextAlign.center,
          ),

          Gap.h24,
          InputWidget.text(
            label: 'Nomor Hand Phone',
            hint: '08xxxxxxxxxx',
            textInputType: TextInputType.phone,
            backgroundColor: BaseColor.background,
            borderColor: BaseColor.accent,
            controller: widget.controller,
            onChanged: (_) => setState(() {}),
          ),
          if (widget.errorMessage != null) ...[
            Gap.h12,
            _ErrorBanner(message: widget.errorMessage!),
          ],
          Gap.h12,
          ButtonWidget(
            text: widget.isLoading ? 'Mengirim OTP...' : 'Kirim Kode OTP',
            enable:
                widget.controller.text.trim().length >= 10 && !widget.isLoading,
            onPressed: widget.isLoading ? null : widget.onSubmit,
          ),
          Gap.h12,
          Text(
            'Hanya untuk mitra terdaftar Mapalus',
            style: BaseTypography.small.toMuted,
            textAlign: TextAlign.center,
          ),
          Gap.h8,
        ],
      ),
    );
  }
}

// ── Step 2: OTP input ─────────────────────────────────────────────────────────

class _OtpStep extends StatelessWidget {
  const _OtpStep({
    super.key,
    required this.phone,
    required this.isLoading,
    required this.errorMessage,
    required this.onCompleted,
    required this.onBack,
  });

  final String phone;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<String> onCompleted;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return _CardWrapper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onBack,
                child: Container(
                  width: BaseSize.w36,
                  height: BaseSize.w36,
                  decoration: BoxDecoration(
                    color: BaseColor.background,
                    borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 18,
                    color: BaseColor.foreground,
                  ),
                ),
              ),
              Gap.w12,
              Text('Verifikasi OTP', style: BaseTypography.heading),
            ],
          ),
          Gap.h16,
          Text(
            'Kode OTP telah dikirim ke',
            style: BaseTypography.small.toMuted,
            textAlign: TextAlign.center,
          ),
          Gap.h4,
          Text(
            phone,
            style: BaseTypography.bodyMedium.bold.toAccent,
            textAlign: TextAlign.center,
          ),
          if (isLoading) ...[
            Gap.h32,
            const Center(
              child: CircularProgressIndicator(color: BaseColor.accent),
            ),
            Gap.h16,
            Text(
              'Memverifikasi...',
              style: BaseTypography.small.toMuted,
              textAlign: TextAlign.center,
            ),
            Gap.h32,
          ] else ...[
            PinPickerWidget(
              label: 'Masukkan 6 digit kode OTP',
              onCompletedPin: onCompleted,
            ),
          ],
          if (errorMessage != null) ...[
            _ErrorBanner(message: errorMessage!),
            Gap.h12,
          ],
          Gap.h8,
        ],
      ),
    );
  }
}

// ── Shared sub-widgets ────────────────────────────────────────────────────────

class _CardWrapper extends StatelessWidget {
  const _CardWrapper({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        BaseSize.w24,
        BaseSize.h24,
        BaseSize.w24,
        BaseSize.h24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BaseSize.radiusMd),
        ),
      ),
      child: child,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.danger.withAlpha(30),
        borderRadius: BorderRadius.circular(BaseSize.radiusSm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: BaseColor.danger,
            size: 16,
          ),
          Gap.w8,
          Expanded(child: Text(message, style: BaseTypography.small.toDanger)),
        ],
      ),
    );
  }
}
