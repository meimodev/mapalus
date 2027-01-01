import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/code_wait.dart';
import 'package:mapalus_flutter_commons/signing/sign_in_controller.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sign-in for both mobile apps: by phone code or with Google. It shows whatever step the
/// person is on, also after a restart, and never leaves by itself: the app does that once
/// `currentUserProvider` has a user. The admin console draws its own.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({
    super.key,
    required this.title,
    this.icon,
    this.asksSimNumber = false,
  });

  final String title;

  /// Shown above the title, to tell the partner app from the consumer app.
  final IconData? icon;

  /// Whether someone new with a Google login may confirm the number of their SIM, to order without an
  /// SMS code. Not for couriers, who need a verified number.
  final bool asksSimNumber;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();

  /// Which way was tried last, to show its error in the right place.
  bool _byGoogle = false;

  /// Of the SIM, once picked. See [pickSimNumber].
  String? _simNumber;
  bool _askedSim = false;

  SignInController get _controller =>
      ref.read(signInControllerProvider.notifier);

  @override
  void dispose() {
    for (final field in [_phone, _code, _name]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _sendCode(String phone) async {
    FocusScope.of(context).unfocus();
    _code.clear();
    setState(() => _byGoogle = false);
    await _controller.sendCode(phone);
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() => _byGoogle = true);
    await _controller.signInWithGoogle();
  }

  Future<void> _pickSimNumber() async {
    final number = await ref.read(pickSimNumberProvider)();
    if (mounted) setState(() => _simNumber = number);
  }

  /// Asks once by itself, also after a restart on this step.
  void _askSimNumber(SignInState state) {
    if (state.step == SignInStep.contact) {
      _askedSim = false;
      _simNumber = null;
    }
    if (_askedSim || !_needsNumber(state)) return;
    _askedSim = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _pickSimNumber());
  }

  bool _needsNumber(SignInState state) =>
      widget.asksSimNumber &&
      state.step == SignInStep.register &&
      (state.session.account?.phone ?? '').isEmpty;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInControllerProvider);
    _askSimNumber(state);
    ref.listen(signInControllerProvider.select((s) => s.step), (_, step) {
      if (step == SignInStep.contact) _code.clear();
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
                      SignInStep.contact => _contactStep(state),
                      SignInStep.code => _codeStep(state),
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

  List<Widget> _contactStep(SignInState state) => [
    _brand(),
    ..._heading(
      widget.title,
      'Masukkan nomor telepon kamu, kami akan kirim kode OTP via SMS.',
    ),
    PhoneField(
      controller: _phone,
      label: 'Nomor telepon',
      error: _byGoogle ? '' : state.error,
      onSubmitted: _sendCode,
    ),
    const Spacer(),
    SizedBox(height: 24.h),
    CodeWait(
      builder: (_, wait) => ListenableBuilder(
        listenable: _phone,
        builder: (_, _) => _submit(
          wait ?? 'Kirim kode OTP',
          state,
          wait == null && _phone.text.isValidIdMobileNational && !state.busy
              ? () => _sendCode(_phone.text)
              : null,
          loading: state.busy && !_byGoogle,
        ),
      ),
    ),
    SizedBox(height: 8.h),
    if (_byGoogle && state.error.isNotEmpty) Center(child: _error(state)),
    MButton(
      label: 'Masuk dengan Google',
      variant: MButtonVariant.tertiary,
      full: true,
      loading: state.busy && _byGoogle,
      onPressed: state.busy ? null : _signInWithGoogle,
    ),
    Center(child: _link('Nomor lama tidak aktif?', _showLostNumber)),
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
      child: CodeWait(
        builder: (_, wait) => _link(
          'Tidak terima kode? ${wait ?? 'Kirim ulang'}',
          wait != null || state.busy ? null : () => _sendCode(state.phone),
        ),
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

  List<Widget> _registerStep(SignInState state) => [
    ..._heading(
      'Hampir selesai',
      'Masukkan nama untuk mempermudah pengantaran.',
    ),
    MField(
      label: 'Nama',
      placeholder: 'Nama lengkap',
      controller: _name,
      textInputAction: TextInputAction.done,
      error: state.error,
    ),
    if (_needsNumber(state)) ..._simNumberPart(state),
    const Spacer(),
    SizedBox(height: 24.h),
    ListenableBuilder(
      listenable: _name,
      builder: (_, _) => _submit(
        'Daftar & masuk',
        state,
        _name.text.trim().isEmpty
            ? null
            : () => _controller.register(
                _name.text.trim(),
                phone: _simNumber ?? '',
              ),
      ),
    ),
  ];

  List<Widget> _simNumberPart(SignInState state) => [
    SizedBox(height: 16.h),
    if (_simNumber case final number? when number.isNotEmpty) ...[
      ProfilGroup(
        children: [
          ProfilRow(
            icon: Icons.sim_card_rounded,
            label: number,
            detail: 'Nomor SIM di HP ini',
          ),
        ],
      ),
      SizedBox(height: 8.h),
      Text(
        'Sudah benar? Penjual dan kurir akan menghubungi nomor ini.',
        style: context.text.caption.copyWith(color: context.colors.inkLo),
      ),
    ] else
      Text(
        'Nomor HP diverifikasi dengan kode SMS saat pesanan pertama.',
        style: context.text.caption.copyWith(color: context.colors.inkLo),
      ),
    if (_simNumber case final number?)
      Align(
        alignment: Alignment.centerLeft,
        child: _link(
          number.isEmpty ? 'Pakai nomor SIM' : 'Pakai nomor lain',
          state.busy
              ? null
              : number.isEmpty
              ? _pickSimNumber
              : () => setState(() => _simNumber = ''),
        ),
      ),
  ];

  List<Widget> _failedStep(SignInState state) => [
    ..._heading('Belum bisa masuk', 'Akun kamu belum bisa dimuat.'),
    _error(state),
    const Spacer(),
    _submit('Coba lagi', state, _controller.retry),
  ];

  // ── Parts ──────────────────────────────────────────────────────────────────

  Widget _brand() => widget.icon == null
      ? const SizedBox.shrink()
      : Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 56.w,
            height: 56.w,
            margin: EdgeInsets.only(bottom: 16.h),
            decoration: context.colors.tile(radius: 16.r),
            child: Icon(widget.icon, color: context.colors.brand, size: 28.sp),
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

  /// Without the SIM there is no code. ADR-0022.
  Future<void> _showLostNumber() async {
    final ask = await showMSheet<bool>(
      context: context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MSheetHeader(
            title: 'Nomor lama tidak aktif?',
            subtitle:
                'Jika akunmu terhubung dengan Google, masuk dengan Google lalu '
                'ganti nomornya. Jika tidak, minta operator menerbitkan ulang '
                'kartu dengan nomor yang sama. Kurir dan mitra juga bisa '
                'menghubungi kami untuk mengganti nomor.',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
            child: MButton(
              label: 'Hubungi kami',
              full: true,
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
          ),
        ],
      ),
    );
    if (ask == true) await contactAdmin();
  }

  Widget _error(SignInState state) => Text(
    state.error,
    style: context.text.body.copyWith(color: context.colors.danger),
  );

  Widget _submit(
    String label,
    SignInState state,
    VoidCallback? onPressed, {
    bool? loading,
  }) => MButton(
    label: label,
    size: MButtonSize.lg,
    full: true,
    loading: loading ?? state.busy,
    onPressed: onPressed,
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
