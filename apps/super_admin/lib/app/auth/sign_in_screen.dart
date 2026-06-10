import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import 'admin_auth.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(adminAuthProvider).signIn(_email.text, _password.text);
      // Router redirect handles navigation on auth state change.
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Gagal masuk.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: AdminCard(
            padding: const EdgeInsets.all(AdminSpace.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Mapalus', style: AdminType.display),
                const SizedBox(height: AdminSpace.x1),
                Text('Konsol Super Admin', style: AdminType.small),
                const SizedBox(height: AdminSpace.x6),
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
                  onSubmitted: (_) => _submit(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AdminSpace.x3),
                  Text(
                    _error!,
                    style: AdminType.small.copyWith(color: BaseColor.danger),
                  ),
                ],
                const SizedBox(height: AdminSpace.x5),
                AdminButton(
                  label: _busy ? 'Memproses…' : 'Masuk',
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
