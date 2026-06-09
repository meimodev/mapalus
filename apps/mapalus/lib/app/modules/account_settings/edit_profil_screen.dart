import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_controller.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Edit. Maps to `screens-pesanan-profil.jsx` ScrProfileEdit.
///
/// UI-only: fields are pre-filled from the signed user where available;
/// DOB and gender are local-only (no model backing) per the revamp scope.
class EditProfilScreen extends ConsumerStatefulWidget {
  const EditProfilScreen({super.key});

  @override
  ConsumerState<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends ConsumerState<EditProfilScreen> {
  int _gender = 0;
  static const _genders = ['Laki-laki', 'Perempuan', 'Lainnya'];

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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(accountSettingsProvider).value?.user;

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: MAppBar(
        title: 'Edit profil',
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Profil tersimpan')));
              Navigator.of(context).maybePop();
            },
            child: Text(
              'Simpan',
              style: BaseTypography.bodyStrong.copyWith(color: BaseColor.brand),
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

          MField(label: 'Nama lengkap', initialValue: user?.name ?? ''),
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
            initialValue: user?.email ?? '',
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: 14.h),
          const MField(
            label: 'Tanggal lahir',
            placeholder: 'dd / mm / yyyy',
            trailing: Icon(Icons.calendar_today_rounded),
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
