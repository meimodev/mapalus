import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/code_wait.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

/// Verifies a phone number by SMS and adds it to the account, which can then also sign in with it.
/// [reason] says why it is asked. With [replaces], the number they have now, they choose another one.
/// Returns true once the number is verified.
Future<bool> showLinkPhoneSheet(
  BuildContext context, {
  required String reason,
  String replaces = '',
}) async =>
    await showMSheet<bool>(
      context: context,
      builder: (_) => LinkPhoneSheet(reason: reason, replaces: replaces),
    ) ??
    false;

class LinkPhoneSheet extends ConsumerStatefulWidget {
  const LinkPhoneSheet({super.key, required this.reason, this.replaces = ''});

  final String reason;
  final String replaces;

  @override
  ConsumerState<LinkPhoneSheet> createState() => _LinkPhoneSheetState();
}

class _LinkPhoneSheetState extends ConsumerState<LinkPhoneSheet> {
  late final _auth = ref.read(authRepoProvider);
  late final _users = ref.read(userRepoProvider);
  late final _phone = TextEditingController(
    text: _replaces
        ? ''
        : PhoneField.textOf(ref.read(currentUserProvider)?.phone ?? ''),
  );
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() => _run(() async {
    // It may have been verified on another phone meanwhile.
    await _auth.refreshAccount();
    if (!_isVerified) {
      await _auth.sendCode(_phone.text, link: true, onReadLater: _finish);
    }
    // Android may have read the code by itself.
    if (_isVerified) return _finish();
    _code.clear();
    if (mounted) setState(() => _codeSent = true);
  });

  Future<void> _confirm() => _run(() async {
    await _auth.confirmCode(_code.text.trim());
    await _finish();
  });

  Future<void> _run(Future<void> Function() body) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await body();
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _replaces => widget.replaces.isNotEmpty;

  bool get _isVerified {
    final phone = _auth.account?.phone ?? '';
    return _replaces
        ? phone == _phone.text.phoneCleanUseCountryCode
        : phone.isNotEmpty;
  }

  bool get _canSend =>
      _phone.text.isValidIdMobileNational &&
      _phone.text.phoneCleanUseCountryCode != widget.replaces;

  /// Once, as Android can read the code while it is also typed.
  Future<void> _finish() async {
    if (_done) return;
    _done = true;
    await _users.reload();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MSheetHeader(
          title: _replaces ? 'Ganti nomor HP' : 'Verifikasi nomor HP',
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.reason,
                style: context.text.body.copyWith(color: context.colors.inkLo),
              ),
              SizedBox(height: 16.h),
              PhoneField(
                label: _replaces ? 'Nomor HP baru' : 'Nomor HP',
                controller: _phone,
                enabled: !_codeSent,
                error: _codeSent ? null : _error,
              ),
              if (_codeSent) ...[
                SizedBox(height: 12.h),
                MField(
                  label: 'Kode OTP',
                  placeholder: '6 angka',
                  controller: _code,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  error: _error,
                ),
              ],
              SizedBox(height: 20.h),
              if (!_codeSent)
                CodeWait(
                  builder: (_, wait) => ListenableBuilder(
                    listenable: _phone,
                    builder: (_, _) => MButton(
                      full: true,
                      size: MButtonSize.lg,
                      label: wait ?? 'Kirim kode OTP',
                      loading: _busy,
                      onPressed: wait == null && !_busy && _canSend
                          ? _sendCode
                          : null,
                    ),
                  ),
                )
              else ...[
                ListenableBuilder(
                  listenable: _code,
                  builder: (_, _) => MButton(
                    full: true,
                    size: MButtonSize.lg,
                    label: 'Verifikasi',
                    loading: _busy,
                    onPressed: _busy || _code.text.trim().length != 6
                        ? null
                        : _confirm,
                  ),
                ),
                SizedBox(height: 8.h),
                CodeWait(
                  builder: (_, wait) => MButton(
                    full: true,
                    variant: MButtonVariant.tertiary,
                    label: wait ?? 'Kirim ulang kode',
                    onPressed: wait != null || _busy ? null : _sendCode,
                  ),
                ),
                MButton(
                  full: true,
                  variant: MButtonVariant.tertiary,
                  label: 'Ubah nomor',
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _codeSent = false;
                          _error = null;
                          _code.clear();
                        }),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
