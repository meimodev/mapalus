import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Edit. Maps to `screens-pesanan-profil.jsx` ScrProfileEdit.
///
/// Persists name and email via [UserRepo.updateProfile], which emits on
/// the user stream so `currentUserProvider` (ADR-0004) refreshes everywhere
/// without a re-login. Pre-fill reads `currentUserProvider` (no local copy).
/// The phone is under "Cara masuk" on the profil hub, as only an SMS code may set it.
class EditProfilScreen extends ConsumerStatefulWidget {
  const EditProfilScreen({super.key});

  @override
  ConsumerState<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends ConsumerState<EditProfilScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _initFrom(UserApp? user) {
    if (_initialized || user == null) return;
    _nameController.text = user.name;
    _emailController.text = user.email;
    _initialized = true;
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    return name
        .split(' ')
        .where((s) => s.isNotEmpty)
        .map((s) => s[0])
        .take(2)
        .join()
        .toUpperCase();
  }

  Future<void> _save() async {
    if (ref.read(currentUserProvider) == null) return;
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama wajib diisi')));
      return;
    }
    final navigator = Navigator.of(context);

    setState(() => _saving = true);
    final saved = await tryOrTell(
      context,
      () => ref
          .read(userRepoProvider)
          .updateProfile(
            (user) => user.copyWith(
              name: _nameController.text.trim(),
              email: _emailController.text.trim(),
            ),
          ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profil tersimpan')));
    await navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    _initFrom(user);

    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: MAppBar(
        title: 'Edit profil',
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              'Simpan',
              style: context.text.bodyStrong.copyWith(
                color: _saving ? context.colors.inkLo : context.colors.brandInk,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          // ── Avatar ──────────────────────────────────────────────
          Center(
            child: Container(
              width: 96.w,
              height: 96.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.brand,
                gradient: context.colors.fade(
                  context.colors.brand,
                  context.colors.brandLo,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _initials(user?.name),
                style: context.text.h2.copyWith(color: context.colors.onBrand),
              ),
            ),
          ),
          SizedBox(height: 24.h),

          MField(label: 'Nama lengkap', controller: _nameController),
          SizedBox(height: 14.h),
          MField(
            label: 'Email',
            placeholder: 'nama@email.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
        ],
      ),
    );
  }
}
