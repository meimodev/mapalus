import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import 'admin_auth.dart';

/// The console's own look on the shared login. No sign-up: admins are added by hand. The router
/// leaves this screen once [adminAccessProvider] says yes.
class AdminSignInScreen extends ConsumerStatefulWidget {
  const AdminSignInScreen({super.key});

  @override
  ConsumerState<AdminSignInScreen> createState() => _AdminSignInScreenState();
}

class _AdminSignInScreenState extends ConsumerState<AdminSignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _byPhone = false;

  SignInController get _controller =>
      ref.read(signInControllerProvider.notifier);

  @override
  void dispose() {
    for (final field in [_email, _password, _phone, _code]) {
      field.dispose();
    }
    super.dispose();
  }

  void _signIn() => _controller.signInWithEmail(_email.text, _password.text);

  void _sendCode() {
    _code.clear();
    _controller.sendCode(_phone.text);
  }

  void _confirm() => _controller.confirmCode(_code.text);

  /// The profile or the admin check may have failed, and an unchanged profile re-asks nothing.
  Future<void> _askAgain() async {
    await _controller.retry();
    if (mounted) ref.invalidate(adminAccessProvider);
  }

  Future<void> _resetPassword() async {
    final sent = await _controller.sendPasswordReset(_email.text);
    if (!sent || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tautan untuk mengganti kata sandi dikirim ke ${_email.text}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInControllerProvider);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AdminSpace.x4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AdminCard(
              padding: const EdgeInsets.all(AdminSpace.x6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Mapalus', style: context.adminText.display),
                  const SizedBox(height: AdminSpace.x1),
                  Text('Konsol Super Admin', style: context.adminText.small),
                  const SizedBox(height: AdminSpace.x6),
                  if (state.session.account != null)
                    ..._access()
                  else if (state.step == SignInStep.code)
                    ..._codeStep(state)
                  else
                    ..._contactStep(state),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Signed in, but not let in (yet).
  List<Widget> _access() {
    final access = ref.watch(adminAccessProvider);
    if (access.isLoading || access.value == true) {
      return const [Center(child: CircularProgressIndicator())];
    }
    return [
      if (access.error case final error?) ...[
        _error(AppException.messageOf(error)),
        const SizedBox(height: AdminSpace.x5),
        AdminButton(label: 'Coba lagi', onPressed: _askAgain),
      ] else
        _error(const AppException('not_admin').message),
      const SizedBox(height: AdminSpace.x3),
      AdminButton(
        label: 'Ganti akun',
        variant: AdminButtonVariant.secondary,
        onPressed: _controller.startOver,
      ),
    ];
  }

  List<Widget> _contactStep(SignInState state) => [
    AdminSegmented(
      segments: const [AdminSegment('Email'), AdminSegment('Telepon')],
      selected: _byPhone ? 1 : 0,
      onChanged: (i) {
        _controller.clearError();
        setState(() => _byPhone = i == 1);
      },
    ),
    const SizedBox(height: AdminSpace.x5),
    if (_byPhone)
      AdminTextField(
        controller: _phone,
        label: 'Nomor telepon',
        keyboardType: TextInputType.phone,
        onSubmitted: (_) => _sendCode(),
      )
    else ...[
      AdminTextField(
        controller: _email,
        label: 'Email',
        keyboardType: TextInputType.emailAddress,
      ),
      const SizedBox(height: AdminSpace.x4),
      AdminTextField(
        controller: _password,
        label: 'Kata sandi',
        obscure: true,
        onSubmitted: (_) => _signIn(),
      ),
    ],
    if (state.error.isNotEmpty) ...[
      const SizedBox(height: AdminSpace.x3),
      _error(state.error),
    ],
    const SizedBox(height: AdminSpace.x5),
    AdminButton(
      label: state.busy
          ? 'Memproses…'
          : _byPhone
          ? 'Kirim kode OTP'
          : 'Masuk',
      onPressed: state.busy
          ? null
          : _byPhone
          ? _sendCode
          : _signIn,
    ),
    if (!_byPhone) ...[
      const SizedBox(height: AdminSpace.x3),
      TextButton(
        onPressed: state.busy ? null : _resetPassword,
        child: Text('Lupa kata sandi?', style: context.adminText.small),
      ),
    ],
  ];

  List<Widget> _codeStep(SignInState state) => [
    Text('Kode dikirim ke ${state.phone}', style: context.adminText.small),
    const SizedBox(height: AdminSpace.x4),
    AdminTextField(
      controller: _code,
      label: 'Kode OTP',
      keyboardType: TextInputType.number,
      onSubmitted: (_) => _confirm(),
    ),
    if (state.error.isNotEmpty) ...[
      const SizedBox(height: AdminSpace.x3),
      _error(state.error),
    ],
    const SizedBox(height: AdminSpace.x5),
    AdminButton(
      label: state.busy ? 'Memproses…' : 'Masuk',
      onPressed: state.busy ? null : _confirm,
    ),
    const SizedBox(height: AdminSpace.x3),
    AdminButton(
      label: 'Kirim ulang kode',
      variant: AdminButtonVariant.secondary,
      onPressed: state.busy ? null : () => _controller.sendCode(state.phone),
    ),
    TextButton(
      onPressed: state.busy ? null : _controller.startOver,
      child: Text('Ganti cara masuk', style: context.adminText.small),
    ),
  ];

  Widget _error(String message) => Text(
    message,
    style: context.adminText.small.copyWith(color: context.colors.danger),
  );
}
