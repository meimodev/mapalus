import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';

final _shopLoginsProvider = FutureProvider.autoDispose
    .family<List<UserApp>, String>(
      (ref, partnerId) => ref.watch(userRepoProvider).readShopLogins(partnerId),
    );

/// The number a courier signs in with and is called on, and the way to change it for one who lost the
/// SIM (ADR-0022).
class LoginPhone extends StatelessWidget {
  const LoginPhone({
    super.key,
    required this.userId,
    required this.name,
    required this.phone,
    this.label = 'Nomor login',
    this.check =
        'Cocokkan wajahnya lewat panggilan video dengan foto KTP dan selfie, '
        'dan telepon nomor barunya.',
    this.onChanged,
  });

  final String userId;
  final String name;
  final String phone;
  final String label;

  /// How the admin makes sure who is asking.
  final String check;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.adminText.label),
            const SizedBox(height: AdminSpace.x2),
            SelectableText(
              phone.isEmpty ? '—' : phone,
              style: context.adminText.body,
            ),
          ],
        ),
      ),
      const SizedBox(width: AdminSpace.x4),
      AdminButton(
        label: 'Ganti nomor',
        variant: AdminButtonVariant.secondary,
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final done = await showDialog<bool>(
            context: context,
            builder: (_) => _ChangeDialog(this),
          );
          if (done != true) return;
          messenger.showSnackBar(
            const SnackBar(content: Text('Nomor login diganti')),
          );
          onChanged?.call();
        },
      ),
    ],
  );
}

/// The logins of a shop. Usually one; none until the owner signs in for the first time.
class ShopLogins extends ConsumerWidget {
  const ShopLogins(this.partnerId, {super.key});

  final String partnerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logins = ref.watch(_shopLoginsProvider(partnerId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (logins) {
        AsyncValue(:final value?) when value.isNotEmpty => [
          for (final user in value)
            LoginPhone(
              userId: user.id,
              name: user.name,
              phone: user.phone,
              label: 'Nomor login ${user.name}',
              check:
                  'Telepon nomor barunya, dan minta ia menyebut pesanan dan '
                  'saldo terakhir tokonya.',
              onChanged: () => ref.invalidate(_shopLoginsProvider(partnerId)),
            ),
        ],
        AsyncValue(hasValue: true) => [
          Text(
            'Belum ada yang masuk ke toko ini.',
            style: context.adminText.small,
          ),
        ],
        AsyncValue(:final error?) => [
          Text(
            'Nomor login belum bisa dimuat: ${AppException.messageOf(error)}',
            style: context.adminText.small.copyWith(
              color: context.colors.danger,
            ),
          ),
        ],
        _ => const [LinearProgressIndicator()],
      },
    );
  }
}

class _ChangeDialog extends ConsumerStatefulWidget {
  const _ChangeDialog(this.login);

  final LoginPhone login;

  @override
  ConsumerState<_ChangeDialog> createState() => _ChangeDialogState();
}

class _ChangeDialogState extends ConsumerState<_ChangeDialog> {
  final _phone = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final phone = _phone.text.trim();
    if (!phone.isValidIdMobileNational) {
      setState(() => _error = const AppException('phone_invalid').message);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(userRepoProvider)
          .changeLoginPhone(
            widget.login.userId,
            phone.phoneCleanUseCountryCode,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppException.messageOf(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final LoginPhone(:name, :check) = widget.login;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text('Ganti nomor login $name?', style: context.adminText.h2),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Siapa pun yang memegang nomor baru bisa masuk ke akun ini dan '
                'menarik saldonya. Pastikan dulu ini benar $name. $check',
                style: context.adminText.body,
              ),
              const SizedBox(height: AdminSpace.x3),
              Text(
                'Semua HP yang sedang masuk ke akun ini dikeluarkan. Pergantian '
                'ini dicatat atas namamu.',
                style: context.adminText.small,
              ),
              const SizedBox(height: AdminSpace.x4),
              AdminTextField(
                controller: _phone,
                label: 'Nomor baru',
                keyboardType: TextInputType.phone,
              ),
              if (_error case final error?) ...[
                const SizedBox(height: AdminSpace.x3),
                Text(
                  error,
                  style: context.adminText.small.copyWith(
                    color: context.colors.danger,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: Text('Batal', style: context.adminText.bodyStrong),
          ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving ? 'Mengganti…' : 'Ganti nomor login',
              style: context.adminText.bodyStrong.copyWith(
                color: context.colors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
