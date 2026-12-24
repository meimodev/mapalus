import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Partner mode — single service handled at a time.
/// `foodGroceries` / `laundry` are order-receiving merchants (→ merchant
/// dashboard); `driver` is the intercity passenger-driver persona (→ driver
/// dashboard); `kurir` is the delivery courier who fulfills food/laundry orders
/// (→ kurir dashboard). See CONTEXT.md "PartnerMode".
enum PartnerMode {
  foodGroceries,
  laundry,
  driver,
  kurir;

  bool get isMerchant => this == foodGroceries || this == laundry;
}

const partnerModeBox = 'partner_mode';

/// The chosen mode, kept per account on this phone: the next person to sign in chooses their own.
/// Merchant modes need a shop, so they count as "not chosen" without one.
class PartnerModeNotifier extends Notifier<PartnerMode?> {
  Box<String> get _box => Hive.box<String>(partnerModeBox);

  @override
  PartnerMode? build() {
    final user = ref.watch(currentUserProvider);
    if (user == null) return null;
    final mode = PartnerMode.values.asNameMap()[_box.get(user.id)];
    return mode != null && mode.isMerchant && user.partnerId == null
        ? null
        : mode;
  }

  Future<void> select(PartnerMode mode) async {
    await _box.put(ref.read(currentUserProvider)!.id, mode.name);
    state = mode;
  }

  /// Clears the chosen service so the gate is shown again. The router redirects
  /// to `/mode-gate` once mode is null. Guarded by an active-order check at the
  /// call site (settings "Ganti layanan").
  Future<void> clear() async {
    await _box.delete(ref.read(currentUserProvider)?.id);
    state = null;
  }
}

final partnerModeProvider = NotifierProvider<PartnerModeNotifier, PartnerMode?>(
  PartnerModeNotifier.new,
);

/// Hard-gate screen — partner must choose a service before using the app. Accounts without a shop
/// can only drive or deliver. Mapalus Revamp `screens-extras.jsx` ScrPartnerMode.
class PartnerModeGateScreen extends ConsumerWidget {
  const PartnerModeGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasShop = ref.watch(currentUserProvider)?.partnerId != null;
    Future<void> choose(PartnerMode mode) => tryOrTell(
      context,
      () => ref.read(partnerModeProvider.notifier).select(mode),
    );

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
                    if (hasShop) ...[
                      _ModeCard(
                        icon: Icons.restaurant_rounded,
                        title: 'Makanan & Minuman',
                        subtitle: 'Terima pesanan makanan dan belanja sembako.',
                        onTap: () => choose(PartnerMode.foodGroceries),
                      ),
                      SizedBox(height: 12.h),
                      _ModeCard(
                        icon: Icons.dry_cleaning_rounded,
                        title: 'Laundry',
                        subtitle: 'Terima pesanan cuci, jemput, dan antar.',
                        onTap: () => choose(PartnerMode.laundry),
                      ),
                      SizedBox(height: 12.h),
                    ],
                    _ModeCard(
                      icon: Icons.local_taxi_rounded,
                      title: 'Driver Antar Kota',
                      subtitle: 'Ambil trip antar kota di Sulawesi Utara.',
                      onTap: () => choose(PartnerMode.driver),
                    ),
                    SizedBox(height: 12.h),
                    _ModeCard(
                      icon: Icons.local_shipping_rounded,
                      title: 'Kurir Pengantaran',
                      subtitle: 'Antar pesanan makanan dan laundry.',
                      onTap: () => choose(PartnerMode.kurir),
                    ),
                    if (!hasShop) ...[
                      SizedBox(height: 16.h),
                      Text(
                        'Punya toko? Hubungi admin Mapalus untuk '
                        'mendaftarkannya, lalu buka lagi aplikasi ini.',
                        style: BaseTypography.caption.copyWith(
                          color: BaseColor.inkLo,
                        ),
                      ),
                      const TextButton(
                        onPressed: contactAdmin,
                        child: Text('Hubungi admin'),
                      ),
                    ],
                    const Spacer(),
                    SizedBox(height: 16.h),
                    MButton(
                      label: 'Keluar',
                      variant: MButtonVariant.tertiary,
                      full: true,
                      onPressed: () => tryOrTell(
                        context,
                        ref.read(userRepoProvider).signOut,
                      ),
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
