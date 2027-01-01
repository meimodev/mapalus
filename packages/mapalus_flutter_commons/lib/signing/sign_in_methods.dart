import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/signing/link_phone_sheet.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

/// "Cara masuk": the phone number and the Google account that open this account. Either can be added, and
/// the number can be replaced (ADR-0022). Nothing without a profile.
class SignInMethods extends ConsumerWidget {
  const SignInMethods({super.key});

  /// Adds Google as a second way to sign in to the same account.
  Future<void> _linkGoogle(BuildContext context, WidgetRef ref) async {
    final auth = ref.read(authRepoProvider);
    final users = ref.read(userRepoProvider);
    await tryOrTell(context, () async {
      await auth.linkGoogle();
      await users.reload();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(currentSessionProvider).account;
    if (account == null || ref.watch(currentUserProvider) == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfilSectionLabel('Cara masuk'),
        ProfilGroup(
          children: [
            ProfilRow(
              icon: Icons.phone_rounded,
              label: 'Nomor HP',
              detail: account.phone.isEmpty
                  ? 'Hubungkan nomor HP'
                  : account.phone,
              onTap: () => showLinkPhoneSheet(
                context,
                replaces: account.phone,
                reason: account.phone.isEmpty
                    ? 'Setelah ini kamu juga bisa masuk dengan kode SMS.'
                    : 'Kami kirim kode SMS ke nomor baru. Setelah itu kamu '
                          'masuk dan dihubungi lewat nomor baru, juga untuk '
                          'pesanan yang sedang berjalan.',
              ),
            ),
            ProfilRow(
              icon: Icons.mail_outline_rounded,
              label: 'Google',
              detail: account.email.isEmpty
                  ? 'Hubungkan, supaya tetap bisa masuk jika nomor hilang'
                  : account.email,
              onTap: account.email.isEmpty
                  ? () => _linkGoogle(context, ref)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
