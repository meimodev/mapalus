import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Metode pembayaran. Maps to `screens-pesanan-profil.jsx`
/// ScrPaymentMethods. The Utama marker persists to the user's
/// `preferredPaymentMethod`; e-wallet *balances* stay static dummy text (R6).
class MetodePembayaranScreen extends ConsumerWidget {
  const MetodePembayaranScreen({super.key});

  Future<void> _setPreferred(WidgetRef ref, UserApp user, String method) async {
    if (user.preferredPaymentMethod == method) return;
    await ref
        .read(userRepoProvider)
        .updateProfile(user.copyWith(preferredPaymentMethod: method));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final preferred = user?.preferredPaymentMethod;

    void onPick(String method) {
      if (user != null) _setPreferred(ref, user, method);
    }

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Metode pembayaran'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 100.h),
        children: [
          const ProfilSectionLabel('E-wallet terhubung'),
          _Wallet(
            name: 'OVO',
            account: '+62 ••• 7890',
            balance: 'Rp 245.000',
            primary: preferred == 'OVO',
            onTap: () => onPick('OVO'),
          ),
          SizedBox(height: 8.h),
          _Wallet(
            name: 'DANA',
            account: '+62 ••• 7890',
            balance: 'Rp 88.500',
            primary: preferred == 'DANA',
            onTap: () => onPick('DANA'),
          ),
          SizedBox(height: 20.h),
          const ProfilSectionLabel('Metode lain'),
          ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.qr_code_rounded,
                iconColor: BaseColor.inkHi,
                label: 'QRIS',
                detail: preferred == 'QRIS'
                    ? 'Utama · scan dari aplikasi pembayaran'
                    : 'Scan dari aplikasi pembayaran',
                onTap: () => onPick('QRIS'),
              ),
              ProfilRow(
                icon: Icons.payments_rounded,
                iconColor: BaseColor.inkHi,
                label: 'Tunai',
                detail: preferred == 'Tunai'
                    ? 'Utama · bayar saat pesanan tiba'
                    : 'Bayar saat pesanan tiba',
                onTap: () => onPick('Tunai'),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: MButton(
            full: true,
            size: MButtonSize.lg,
            variant: MButtonVariant.secondary,
            label: 'Hubungkan e-wallet baru',
            leading: const Icon(Icons.add_rounded),
            onPressed: () {},
          ),
        ),
      ),
    );
  }
}

class _Wallet extends StatelessWidget {
  const _Wallet({
    required this.name,
    required this.account,
    required this.balance,
    this.primary = false,
    this.onTap,
  });

  final String name;
  final String account;
  final String balance;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MCard(
      borderColor: primary ? BaseColor.brand : BaseColor.border,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: BaseColor.brand,
              borderRadius: BorderRadius.circular(10.r),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: 18.sp,
              color: BaseColor.onBrand,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: BaseTypography.bodyStrong.copyWith(
                        color: BaseColor.inkHi,
                      ),
                    ),
                    if (primary) ...[
                      SizedBox(width: 6.w),
                      const MBadge(
                        label: 'Utama',
                        tone: MBadgeTone.brand,
                        dense: true,
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  account,
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
              ],
            ),
          ),
          Text(
            balance,
            style: BaseTypography.bodyStrong.copyWith(color: BaseColor.inkHi),
          ),
        ],
      ),
    );
  }
}
