import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Edit. Maps to `screens-pesanan-profil.jsx` ScrProfileEdit.
///
/// Persists name/email/DOB/gender via [UserRepo.updateProfile], which emits on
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
  DateTime? _dob;
  int _gender = 0;
  bool _initialized = false;
  bool _saving = false;

  static const _genders = ['Laki-laki', 'Perempuan', 'Lainnya'];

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
    _dob = user.dateOfBirth;
    final idx = _genders.indexOf(user.gender ?? '');
    if (idx >= 0) _gender = idx;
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

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 20),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _save() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(userRepoProvider)
          .updateProfile(
            user.copyWith(
              name: _nameController.text.trim(),
              email: _emailController.text.trim(),
              dateOfBirth: _dob,
              gender: _genders[_gender],
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profil tersimpan')));
      await Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan profil, coba lagi')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
            child: SizedBox(
              width: 96.w,
              height: 96.w,
              child: Stack(
                children: [
                  Container(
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
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: BaseColor.brand,
                        shape: BoxShape.circle,
                        border: Border.all(color: BaseColor.canvas, width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.photo_camera_rounded,
                        size: 14.sp,
                        color: BaseColor.onBrand,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 24.h),

          MField(label: 'Nama lengkap', controller: _nameController),
          SizedBox(height: 14.h),
          MField(
            label: 'Nomor telepon',
            initialValue: user?.phone ?? '',
            enabled: false,
            trailing: const Icon(Icons.verified_rounded),
          ),
          SizedBox(height: 14.h),
          MField(
            label: 'Email',
            placeholder: 'nama@email.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: 14.h),
          GestureDetector(
            onTap: _pickDob,
            child: AbsorbPointer(
              child: MField(
                key: ValueKey(_dob),
                label: 'Tanggal lahir',
                placeholder: 'dd / mm / yyyy',
                initialValue: _dob == null ? '' : _dob!.ddMmmmYyyy,
                trailing: const Icon(Icons.calendar_today_rounded),
              ),
            ),
          ),
          SizedBox(height: 14.h),

          // ── Gender segmented ───────────────────────────────────
          Text(
            'Jenis kelamin',
            style: BaseTypography.bodyStrong.copyWith(
              fontSize: 13.sp,
              color: BaseColor.ink,
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              for (var i = 0; i < _genders.length; i++) ...[
                if (i != 0) SizedBox(width: 8.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _gender = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      decoration: BoxDecoration(
                        color: _gender == i
                            ? BaseColor.brandSoft
                            : BaseColor.surface,
                        border: Border.all(
                          color: _gender == i
                              ? BaseColor.brand
                              : BaseColor.border,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _genders[i],
                        style: BaseTypography.body.copyWith(
                          fontSize: 13.sp,
                          color: BaseColor.inkHi,
                          fontWeight: _gender == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
