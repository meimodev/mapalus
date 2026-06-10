import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Partner mode — single service handled at a time.
/// `foodGroceries` / `laundry` are order-receiving merchants (→ merchant
/// dashboard); `driver` is the intercity passenger-driver persona (→ driver
/// dashboard); `kurir` is the delivery courier who fulfills food/laundry orders
/// (→ kurir dashboard). See CONTEXT.md "PartnerMode".
enum PartnerMode { foodGroceries, laundry, driver, kurir }

const _modeBoxName = 'partner_mode';
const _modeKey = 'mode';

class PartnerModeNotifier extends Notifier<PartnerMode?> {
  @override
  PartnerMode? build() {
    if (!Hive.isBoxOpen(_modeBoxName)) return null;
    final raw = Hive.box<String>(_modeBoxName).get(_modeKey);
    if (raw == 'foodGroceries') return PartnerMode.foodGroceries;
    if (raw == 'laundry') return PartnerMode.laundry;
    if (raw == 'driver') return PartnerMode.driver;
    if (raw == 'kurir') return PartnerMode.kurir;
    return null;
  }

  Future<void> select(PartnerMode mode) async {
    final box = Hive.isBoxOpen(_modeBoxName)
        ? Hive.box<String>(_modeBoxName)
        : await Hive.openBox<String>(_modeBoxName);
    await box.put(_modeKey, mode.name);
    state = mode;
  }

  /// Clears the chosen service so the gate is shown again. The router redirects
  /// to `/mode-gate` once mode is null. Guarded by an active-order check at the
  /// call site (settings "Ganti layanan").
  Future<void> clear() async {
    final box = Hive.isBoxOpen(_modeBoxName)
        ? Hive.box<String>(_modeBoxName)
        : await Hive.openBox<String>(_modeBoxName);
    await box.delete(_modeKey);
    state = null;
  }
}

final partnerModeProvider = NotifierProvider<PartnerModeNotifier, PartnerMode?>(
  PartnerModeNotifier.new,
);

/// Hard-gate screen — partner must choose Makanan/Minuman OR Laundry before
/// using the app. Mapalus Revamp `screens-extras.jsx` ScrPartnerMode.
class PartnerModeGateScreen extends ConsumerWidget {
  const PartnerModeGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24.w, 32.h, 24.w, 24.h),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 56.h,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Pilih layanan', style: BaseTypography.displayMd),
                    SizedBox(height: 8.h),
                    Text(
                      'Akun mitra hanya bisa melayani satu jenis layanan dalam '
                      'satu waktu. Kamu harus menyelesaikan semua pesanan aktif '
                      'sebelum berpindah layanan.',
                      style: BaseTypography.body.copyWith(
                        color: BaseColor.inkLo,
                      ),
                    ),
                    SizedBox(height: 28.h),
                    _ModeCard(
                      icon: Icons.restaurant_rounded,
                      title: 'Makanan & Minuman',
                      subtitle: 'Terima pesanan makanan dan belanja sembako.',
                      onTap: () async {
                        await ref
                            .read(partnerModeProvider.notifier)
                            .select(PartnerMode.foodGroceries);
                        if (context.mounted) context.goNamed('home');
                      },
                    ),
                    SizedBox(height: 12.h),
                    _ModeCard(
                      icon: Icons.dry_cleaning_rounded,
                      title: 'Laundry',
                      subtitle: 'Terima pesanan cuci, jemput, dan antar.',
                      onTap: () async {
                        await ref
                            .read(partnerModeProvider.notifier)
                            .select(PartnerMode.laundry);
                        if (context.mounted) context.goNamed('home');
                      },
                    ),
                    SizedBox(height: 12.h),
                    _ModeCard(
                      icon: Icons.local_taxi_rounded,
                      title: 'Driver Antar Kota',
                      subtitle: 'Ambil trip antar kota di Sulawesi Utara.',
                      onTap: () async {
                        await ref
                            .read(partnerModeProvider.notifier)
                            .select(PartnerMode.driver);
                        if (context.mounted) context.goNamed('home');
                      },
                    ),
                    SizedBox(height: 12.h),
                    _ModeCard(
                      icon: Icons.local_shipping_rounded,
                      title: 'Kurir Pengantaran',
                      subtitle: 'Antar pesanan makanan dan laundry.',
                      onTap: () async {
                        await ref
                            .read(partnerModeProvider.notifier)
                            .select(PartnerMode.kurir);
                        if (context.mounted) context.goNamed('home');
                      },
                    ),
                    const Spacer(),
                    const MToast(
                      tone: MToastTone.warning,
                      title: 'Catatan penting',
                      message:
                          'Setelah dipilih, layanan tidak bisa diubah selama masih '
                          'ada pesanan aktif.',
                      icon: Icons.warning_amber_rounded,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      onTap: onTap,
      padding: EdgeInsets.all(18.w),
      child: Row(
        children: [
          Container(
            width: 56.w,
            height: 56.w,
            decoration: BoxDecoration(
              color: BaseColor.brandSoft,
              borderRadius: BorderRadius.circular(16.r),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: BaseColor.brand, size: 26.sp),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: BaseTypography.h3),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            size: 18.sp,
            color: BaseColor.inkLo,
          ),
        ],
      ),
    );
  }
}
