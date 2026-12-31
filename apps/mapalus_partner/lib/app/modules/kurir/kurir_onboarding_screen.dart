import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../widgets/photo_field.dart';
import '../balance/bank_account_fields.dart';

/// Self-serve kurir registration. Creates a `pending` Driver; an admin approves
/// before the kurir can claim. See CONTEXT.md "Pendaftaran kurir".
class KurirOnboardingScreen extends ConsumerStatefulWidget {
  const KurirOnboardingScreen({super.key});

  @override
  ConsumerState<KurirOnboardingScreen> createState() =>
      _KurirOnboardingScreenState();
}

class _KurirOnboardingScreenState extends ConsumerState<KurirOnboardingScreen> {
  late final _user = ref.read(currentUserProvider);
  late final _name = TextEditingController(text: _user?.name);
  final _vehicle = TextEditingController();
  final _plate = TextEditingController();
  final _account = BankAccountInput();
  final _photos = <IdPhoto, File>{};
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _vehicle.dispose();
    _plate.dispose();
    _account.dispose();
    super.dispose();
  }

  /// Verified by SMS, or empty. The database refuses any other number.
  String get _phone => ref.read(currentSessionProvider).account?.phone ?? '';

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _phone.isNotEmpty &&
      _account.isComplete &&
      _photos.length == IdPhoto.values.length;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    // Always starts as `pending`; an admin approves it.
    final driver = Driver(
      id: _user!.id,
      name: _name.text.trim(),
      phone: _phone,
      vehicle: _vehicle.text.trim(),
      plate: _plate.text.trim(),
      bank: _account.bank,
      accountNumber: _account.number,
      accountOwner: _account.owner,
      createdAt: DateTime.now(),
    );
    final done = await tryOrTell(
      context,
      () => ref.read(driverRepoProvider).register(driver, _photos),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (done) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(currentSessionProvider);
    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: const MAppBar(title: 'Daftar kurir'),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            Text(
              'Lengkapi data kamu. Akun akan ditinjau admin sebelum bisa '
              'mengambil pesanan.',
              style: context.text.body.copyWith(color: context.colors.inkLo),
            ),
            SizedBox(height: 20.h),
            MField(
              label: 'Nama lengkap',
              controller: _name,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 12.h),
            ProfilGroup(
              children: [
                ProfilRow(
                  icon: Icons.phone_rounded,
                  label: 'Nomor telepon',
                  detail: _phone.isEmpty ? 'Verifikasi nomor HP' : _phone,
                  onTap: _phone.isEmpty
                      ? () => showLinkPhoneSheet(
                          context,
                          reason:
                              'Pelanggan dan admin menghubungi nomor ini. Kami '
                              'kirim kode SMS untuk memastikan nomornya aktif.',
                        )
                      : null,
                ),
              ],
            ),
            SizedBox(height: 12.h),
            MField(label: 'Kendaraan (mis. Honda Beat)', controller: _vehicle),
            SizedBox(height: 12.h),
            MField(label: 'Plat nomor', controller: _plate),
            SizedBox(height: 20.h),
            Text(
              'Saldo yang kamu tarik ditransfer admin ke rekening ini.',
              style: context.text.body.copyWith(color: context.colors.inkLo),
            ),
            SizedBox(height: 16.h),
            BankAccountFields(_account, onChanged: (_) => setState(() {})),
            SizedBox(height: 20.h),
            Text(
              'Hanya admin yang melihat foto KTP dan selfie, untuk memastikan '
              'identitasmu. Keduanya disimpan sampai kamu minta dihapus atau '
              'menghapus akunmu.',
              style: context.text.body.copyWith(color: context.colors.inkLo),
            ),
            for (final photo in IdPhoto.values) ...[
              SizedBox(height: 16.h),
              Text(photo.label, style: context.text.bodyStrong),
              SizedBox(height: 8.h),
              PhotoField(
                name: photo.label,
                file: _photos[photo],
                icon: photo == IdPhoto.ktp
                    ? Icons.badge_outlined
                    : Icons.person_outline_rounded,
                selfie: photo == IdPhoto.selfie,
                onPicked: (file) => setState(() => _photos[photo] = file),
              ),
            ],
            SizedBox(height: 24.h),
            MButton(
              label: 'Daftar',
              full: true,
              loading: _submitting,
              onPressed: _valid && !_submitting ? _submit : null,
            ),
          ],
        ),
      ),
    );
  }
}
