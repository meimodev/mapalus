import 'package:flutter/material.dart';
import 'package:mapalus/app/modules/account_settings/widgets/profil_widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Metode pembayaran. Maps to `screens-pesanan-profil.jsx`
/// ScrPaymentMethods. UI-only with static sample data.
class MetodePembayaranScreen extends StatelessWidget {
  const MetodePembayaranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Metode pembayaran'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 100.h),
        children: [
          const ProfilSectionLabel('E-wallet terhubung'),
          const _Wallet(
            name: 'OVO',
            account: '+62 ••• 7890',
            balance: 'Rp 245.000',
            primary: true,
          ),
          SizedBox(height: 8.h),
          const _Wallet(
            name: 'DANA',
            account: '+62 ••• 7890',
            balance: 'Rp 88.500',
          ),
          SizedBox(height: 20.h),
          const ProfilSectionLabel('Metode lain'),
          const ProfilGroup(
            children: [
              ProfilRow(
                icon: Icons.qr_code_rounded,
                iconColor: BaseColor.inkHi,
                label: 'QRIS',
                detail: 'Scan dari aplikasi pembayaran',
                showChevron: false,
              ),
              ProfilRow(
                icon: Icons.payments_rounded,
                iconColor: BaseColor.inkHi,
                label: 'Tunai',
                detail: 'Bayar saat pesanan tiba',
                showChevron: false,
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
  });

  final String name;
  final String account;
  final String balance;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return MCard(
      borderColor: primary ? BaseColor.brand : BaseColor.border,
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
