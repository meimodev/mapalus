import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Adds a second way to sign in to the same account.
Future<void> showLinkLoginSheet(
  BuildContext context, {
  required bool byPhone,
}) => showMSheet<void>(
  context: context,
  builder: (_) => LinkLoginSheet(byPhone: byPhone),
);

class LinkLoginSheet extends ConsumerStatefulWidget {
  const LinkLoginSheet({super.key, required this.byPhone});

  final bool byPhone;

  @override
  ConsumerState<LinkLoginSheet> createState() => _LinkLoginSheetState();
}

class _LinkLoginSheetState extends ConsumerState<LinkLoginSheet> {
  final _contact = TextEditingController();
  final _secret = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _contact.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = ref.read(authRepoProvider);
    final users = ref.read(userRepoProvider);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final byPhone = widget.byPhone;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!byPhone) {
        await auth.linkEmail(_contact.text, _secret.text);
      } else if (!_codeSent) {
        await auth.sendCode(_contact.text, link: true);
        // Android may have read the code by itself.
        if (auth.account?.phone.isEmpty ?? true) {
          if (mounted) setState(() => _codeSent = true);
          return;
        }
      } else {
        await auth.confirmCode(_secret.text.trim());
      }
      await users.reload();
      if (mounted) navigator.pop();
      if (!byPhone) {
        // The email is linked either way, so a failed mail is not a failed link.
        try {
          await auth.sendEmailVerification();
        } catch (_) {
          const notSent = AppException('email_not_sent');
          messenger.showSnackBar(SnackBar(content: Text(notSent.message)));
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = AppException.messageOf(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _ready => widget.byPhone
      ? (_codeSent
            ? _secret.text.trim().length == 6
            : _contact.text.isValidIdMobileNational)
      : _contact.text.contains('@') && _secret.text.length >= 6;

  @override
  Widget build(BuildContext context) {
    final byPhone = widget.byPhone;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20.w,
        4.h,
        20.w,
        MediaQuery.of(context).viewInsets.bottom + 20.h,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MSheetHeader(
            title: byPhone ? 'Hubungkan nomor HP' : 'Hubungkan email',
          ),
          Text(
            byPhone
                ? 'Setelah ini kamu juga bisa masuk dengan kode SMS.'
                : 'Setelah ini kamu juga bisa masuk dengan email. Kami kirim '
                      'tautan untuk memastikan alamat ini milikmu.',
            style: context.text.body.copyWith(color: context.colors.inkLo),
          ),
          SizedBox(height: 16.h),
          MField(
            label: byPhone ? 'Nomor HP' : 'Email',
            placeholder: byPhone ? '0812 3456 7890' : 'nama@email.com',
            controller: _contact,
            enabled: !_codeSent,
            keyboardType: byPhone
                ? TextInputType.phone
                : TextInputType.emailAddress,
            error: byPhone && !_codeSent ? _error : null,
          ),
          if (_codeSent || !byPhone) ...[
            SizedBox(height: 12.h),
            MField(
              label: byPhone ? 'Kode OTP' : 'Buat kata sandi',
              placeholder: byPhone ? '6 angka' : 'Minimal 6 karakter',
              controller: _secret,
              obscureText: !byPhone,
              keyboardType: byPhone ? TextInputType.number : null,
              inputFormatters: byPhone
                  ? [FilteringTextInputFormatter.digitsOnly]
                  : null,
              error: _error,
            ),
          ],
          SizedBox(height: 20.h),
          ListenableBuilder(
            listenable: Listenable.merge([_contact, _secret]),
            builder: (_, _) => MButton(
              full: true,
              size: MButtonSize.lg,
              label: byPhone && !_codeSent ? 'Kirim kode OTP' : 'Hubungkan',
              loading: _busy,
              onPressed: _busy || !_ready ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}
