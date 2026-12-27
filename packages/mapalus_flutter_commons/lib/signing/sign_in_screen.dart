import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/sign_in_controller.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sign-in for both mobile apps: by phone code or by email and password. It shows whatever step the
/// person is on, also after a restart, and never leaves by itself: the app does that once
/// `currentUserProvider` has a user. The admin console draws its own.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, required this.title, this.icon});

  final String title;

  /// Shown above the title, to tell the partner app from the consumer app.
  final IconData? icon;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  bool _byEmail = false;
  bool _newAccount = false;

  SignInController get _controller =>
      ref.read(signInControllerProvider.notifier);

  @override
  void dispose() {
    for (final field in [_phone, _email, _password, _code, _name]) {
      field.dispose();
    }
    super.dispose();
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _sendCode(String phone) async {
    FocusScope.of(context).unfocus();
    _code.clear();
    await _controller.sendCode(phone);
  }

  Future<void> _resetPassword() async {
    final sent = await _controller.sendPasswordReset(_email.text);
    if (sent && mounted) {
      _say('Tautan untuk mengganti kata sandi dikirim ke ${_email.text}');
    }
  }

  Future<void> _resendVerification() async {
    final sent = await _controller.resendVerification();
    if (sent && mounted) _say('Email verifikasi dikirim ulang');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInControllerProvider);
    ref.listen(signInControllerProvider.select((s) => s.step), (_, step) {
      if (step == SignInStep.contact) {
        _code.clear();
        _password.clear();
      }
    });
    final atStart =
        state.step == SignInStep.contact || state.step == SignInStep.done;

    return PopScope(
      canPop: atStart,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _controller.startOver();
      },
      child: Scaffold(
        backgroundColor: context.colors.canvas,
        appBar: MAppBar(
          title: '',
          leading: atStart
              ? null
              : IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  color: context.colors.inkHi,
                  tooltip: 'Kembali',
                  onPressed: _controller.startOver,
                ),
        ),
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: switch (state.step) {
                      SignInStep.contact =>
                        _byEmail ? _emailStep(state) : _phoneStep(state),
                      SignInStep.code => _codeStep(state),
                      SignInStep.verifyEmail => _verifyEmailStep(state),
                      SignInStep.register => _registerStep(state),
                      SignInStep.failed => _failedStep(state),
                      SignInStep.done => const [
                        Expanded(child: Center(child: MLoading())),
                      ],
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Steps ──────────────────────────────────────────────────────────────────

  List<Widget> _phoneStep(SignInState state) => [
    _brand(),
    ..._heading(
      widget.title,
      'Masukkan nomor telepon kamu, kami akan kirim kode OTP via SMS.',
    ),
    _PhoneField(
      controller: _phone,
      label: 'Nomor telepon',
      error: state.error,
      onSubmitted: _sendCode,
    ),
    const Spacer(),
    SizedBox(height: 24.h),
    ListenableBuilder(
      listenable: _phone,
      builder: (_, _) => _submit(
        'Kirim kode OTP',
        state,
        _phone.text.isValidIdMobileNational
            ? () => _sendCode(_phone.text)
            : null,
      ),
    ),
    SizedBox(height: 8.h),
    _other('Masuk dengan email', state, () => _switchTo(byEmail: true)),
    const _Terms(),
  ];

  List<Widget> _emailStep(SignInState state) => [
    _brand(),
    ..._heading(
      _newAccount ? 'Buat akun' : widget.title,
      _newAccount
          ? 'Kami akan kirim email untuk memastikan alamat ini milikmu.'
          : 'Masukkan email dan kata sandi kamu.',
    ),
    MField(
      label: 'Email',
      placeholder: 'nama@email.com',
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
    ),
    SizedBox(height: 14.h),
    MField(
      label: 'Kata sandi',
      placeholder: 'Minimal 6 karakter',
      controller: _password,
      obscureText: true,
      textInputAction: TextInputAction.done,
      error: state.error,
      onSubmitted: (_) => _submitEmail(),
    ),
    if (!_newAccount)
      Align(
        alignment: Alignment.centerRight,
        child: ListenableBuilder(
          listenable: _email,
          builder: (_, _) => _link(
            'Lupa kata sandi?',
            state.busy || _email.text.trim().isEmpty ? null : _resetPassword,
          ),
        ),
      ),
    const Spacer(),
    SizedBox(height: 24.h),
    ListenableBuilder(
      listenable: Listenable.merge([_email, _password]),
      builder: (_, _) => _submit(
        _newAccount ? 'Daftar' : 'Masuk',
        state,
        _email.text.trim().isEmpty || _password.text.isEmpty
            ? null
            : _submitEmail,
      ),
    ),
    SizedBox(height: 8.h),
    _other(
      _newAccount ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar',
      state,
      () => _switchTo(newAccount: !_newAccount),
    ),
    _other(
      'Masuk dengan nomor telepon',
      state,
      () => _switchTo(byEmail: false),
    ),
    const _Terms(),
  ];

  List<Widget> _codeStep(SignInState state) => [
    ..._heading(
      'Masukkan kode OTP',
      'Kode 6 digit telah dikirim ke ${state.phone.phoneCleanUseCountryCode}.',
    ),
    PinPickerWidget(
      controller: _code,
      label: '',
      errorText: state.error,
      onCompletedPin: _controller.confirmCode,
    ),
    SizedBox(height: 12.h),
    Center(
      child: _link(
        'Tidak terima kode? Kirim ulang',
        state.busy ? null : () => _sendCode(state.phone),
      ),
    ),
    const Spacer(),
    // PinPickerWidget submits by itself; the button is for trying the same code again.
    ListenableBuilder(
      listenable: _code,
      builder: (_, _) => _submit(
        'Verifikasi',
        state,
        _code.text.length == 6
            ? () => _controller.confirmCode(_code.text)
            : null,
      ),
    ),
  ];

  List<Widget> _verifyEmailStep(SignInState state) => [
    ..._heading(
      'Cek email kamu',
      'Buka tautan yang kami kirim ke ${state.session.account?.email ?? ''}, '
          'lalu kembali ke sini.',
    ),
    _error(state),
    const Spacer(),
    _submit('Sudah saya buka', state, _controller.checkEmail),
    SizedBox(height: 8.h),
    _other('Kirim ulang email', state, _resendVerification),
  ];

  List<Widget> _registerStep(SignInState state) {
    // The number is already known after signing in with it.
    final needsPhone = (state.session.account?.phone ?? '').isEmpty;
    return [
      ..._heading(
        'Hampir selesai',
        'Masukkan nama untuk mempermudah pengantaran.',
      ),
      MField(
        label: 'Nama',
        placeholder: 'Nama lengkap',
        controller: _name,
        textInputAction: needsPhone
            ? TextInputAction.next
            : TextInputAction.done,
        error: needsPhone ? null : state.error,
      ),
      if (needsPhone) ...[
        SizedBox(height: 14.h),
        _PhoneField(
          controller: _phone,
          label: 'Nomor telepon yang bisa dihubungi',
          error: state.error,
        ),
      ],
      const Spacer(),
      SizedBox(height: 24.h),
      ListenableBuilder(
        listenable: Listenable.merge([_name, _phone]),
        builder: (_, _) => _submit(
          'Daftar & masuk',
          state,
          _name.text.trim().isEmpty ||
                  (needsPhone && !_phone.text.isValidIdMobileNational)
              ? null
              : () => _controller.register(
                  _name.text.trim(),
                  phone: needsPhone ? _phone.text : '',
                ),
        ),
      ),
    ];
  }

  List<Widget> _failedStep(SignInState state) => [
    ..._heading('Belum bisa masuk', 'Akun kamu belum bisa dimuat.'),
    _error(state),
    const Spacer(),
    _submit('Coba lagi', state, _controller.retry),
  ];

  // ── Parts ──────────────────────────────────────────────────────────────────

  void _switchTo({bool? byEmail, bool newAccount = false}) {
    _controller.clearError();
    setState(() {
      _byEmail = byEmail ?? _byEmail;
      _newAccount = newAccount;
    });
  }

  void _submitEmail() {
    FocusScope.of(context).unfocus();
    _newAccount
        ? _controller.signUpWithEmail(_email.text, _password.text)
        : _controller.signInWithEmail(_email.text, _password.text);
  }

  Widget _brand() => widget.icon == null
      ? const SizedBox.shrink()
      : Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 56.w,
            height: 56.w,
            margin: EdgeInsets.only(bottom: 16.h),
            decoration: BoxDecoration(
              color: context.colors.brandSoft,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Icon(
              widget.icon,
              color: context.colors.brandInk,
              size: 28.sp,
            ),
          ),
        );

  List<Widget> _heading(String title, String subtitle) => [
    Text(title, style: context.text.displayMd),
    SizedBox(height: 8.h),
    Text(
      subtitle,
      style: context.text.body.copyWith(color: context.colors.inkLo),
    ),
    SizedBox(height: 32.h),
  ];

  Widget _error(SignInState state) => Text(
    state.error,
    style: context.text.body.copyWith(color: context.colors.danger),
  );

  Widget _submit(String label, SignInState state, VoidCallback? onPressed) =>
      MButton(
        label: label,
        size: MButtonSize.lg,
        full: true,
        loading: state.busy,
        onPressed: onPressed,
      );

  Widget _other(String label, SignInState state, VoidCallback onPressed) =>
      MButton(
        label: label,
        variant: MButtonVariant.tertiary,
        full: true,
        onPressed: state.busy ? null : onPressed,
      );

  Widget _link(String label, VoidCallback? onPressed) => TextButton(
    onPressed: onPressed,
    child: Text(
      label,
      style: context.text.caption.w600.copyWith(
        color: onPressed == null
            ? context.colors.inkDim
            : context.colors.brandInk,
      ),
    ),
  );
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({
    required this.controller,
    required this.label,
    required this.error,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String error;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => MField(
    label: label,
    placeholder: '812 3456 7890',
    controller: controller,
    keyboardType: TextInputType.phone,
    textInputAction: TextInputAction.done,
    inputFormatters: const [IndonesianPhoneInputFormatter()],
    error: error,
    onSubmitted: onSubmitted,
    leading: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('🇮🇩', style: TextStyle(fontSize: 16.sp)),
        SizedBox(width: 6.w),
        Text(
          '+62',
          style: context.text.bodyMedium.copyWith(color: context.colors.inkHi),
        ),
        SizedBox(width: 8.w),
        Container(width: 1, height: 18.h, color: context.colors.border),
      ],
    ),
  );
}

class _Terms extends StatefulWidget {
  const _Terms();

  @override
  State<_Terms> createState() => _TermsState();
}

class _TermsState extends State<_Terms> {
  final _openTerms = TapGestureRecognizer()
    ..onTap = () => launchUrl(AppRepo.termsUrl);
  final _openPrivacy = TapGestureRecognizer()
    ..onTap = () => launchUrl(AppRepo.privacyUrl);

  @override
  void dispose() {
    _openTerms.dispose();
    _openPrivacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text.caption.copyWith(
      fontSize: 11.sp,
      color: context.colors.inkLo,
      height: 16 / 11,
    );
    final name = text.w600.copyWith(color: context.colors.brandInk);
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 0),
      child: Text.rich(
        TextSpan(
          style: text,
          children: [
            const TextSpan(text: 'Dengan melanjutkan, kamu menyetujui '),
            TextSpan(
              text: 'Syarat Layanan',
              style: name,
              recognizer: _openTerms,
            ),
            const TextSpan(text: ' dan '),
            TextSpan(
              text: 'Kebijakan Privasi',
              style: name,
              recognizer: _openPrivacy,
            ),
            const TextSpan(text: ' Mapalus.'),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
