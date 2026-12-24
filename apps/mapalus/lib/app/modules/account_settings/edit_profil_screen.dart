import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Edit. Maps to `screens-pesanan-profil.jsx` ScrProfileEdit.
///
/// Persists name, phone and email via [UserRepo.updateProfile], which emits on
/// the user stream so `currentUserProvider` (ADR-0004) refreshes everywhere
/// without a re-login. Pre-fill reads `currentUserProvider` (no local copy).
class EditProfilScreen extends ConsumerStatefulWidget {
  const EditProfilScreen({super.key});

  @override
  ConsumerState<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends ConsumerState<EditProfilScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  /// The number they sign in with, which only a new SMS code may change. Without one, the phone is
  /// just a contact number for merchants and couriers.
  String get _loginPhone =>
      ref.read(currentSessionProvider).account?.phone ?? '';

  void _initFrom(UserApp? user) {
    if (_initialized || user == null) return;
    _nameController.text = user.name;
    _emailController.text = user.email;
    _phoneController.text = _loginPhone.isEmpty ? user.phone : _loginPhone;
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
    final phone = _phoneController.text.trim();
    final problem = _nameController.text.trim().isEmpty
        ? 'Nama wajib diisi'
        : _loginPhone.isEmpty && !phone.isValidIdMobileNational
        ? 'Nomor telepon tidak valid'
        : null;
    if (problem != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(problem)));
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
              phone: phone.isEmpty ? '' : phone.phoneCleanUseCountryCode,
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
      backgroundColor: BaseColor.canvas,
      appBar: MAppBar(
        title: 'Edit profil',
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              'Simpan',
              style: BaseTypography.bodyStrong.copyWith(
                color: _saving ? BaseColor.inkLo : BaseColor.brand,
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
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [BaseColor.brand, BaseColor.brandLo],
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _initials(user?.name),
                style: BaseTypography.h2.copyWith(
                  color: BaseColor.onBrand,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(height: 24.h),

          MField(label: 'Nama lengkap', controller: _nameController),
          SizedBox(height: 14.h),
          MField(
            label: 'Nomor telepon',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            enabled: _loginPhone.isEmpty,
            trailing: _loginPhone.isEmpty
                ? null
                : const Icon(Icons.verified_rounded),
          ),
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
