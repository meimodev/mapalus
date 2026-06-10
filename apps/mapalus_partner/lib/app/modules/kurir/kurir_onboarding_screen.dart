import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';

/// Self-serve kurir registration. Creates a `pending` Driver; an admin approves
/// before the kurir can claim. See CONTEXT.md "Pendaftaran kurir".
class KurirOnboardingScreen extends ConsumerStatefulWidget {
  const KurirOnboardingScreen({super.key});

  @override
  ConsumerState<KurirOnboardingScreen> createState() =>
      _KurirOnboardingScreenState();
}

class _KurirOnboardingScreenState extends ConsumerState<KurirOnboardingScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _vehicle = TextEditingController();
  final _plate = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _vehicle.dispose();
    _plate.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty && _phone.text.trim().isNotEmpty;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    await ref
        .read(kurirActionsProvider.notifier)
        .register(
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          vehicle: _vehicle.text.trim(),
          plate: _plate.text.trim(),
        );
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Daftar kurir'),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(20.w),
          children: [
            Text(
              'Lengkapi data kamu. Akun akan ditinjau admin sebelum bisa '
              'mengambil pesanan.',
              style: BaseTypography.body.copyWith(color: BaseColor.inkLo),
            ),
            SizedBox(height: 20.h),
            MField(
              label: 'Nama lengkap',
              controller: _name,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 12.h),
            MField(
              label: 'Nomor telepon',
              controller: _phone,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
            ),
            SizedBox(height: 12.h),
            MField(label: 'Kendaraan (mis. Honda Beat)', controller: _vehicle),
            SizedBox(height: 12.h),
            MField(label: 'Plat nomor', controller: _plate),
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
