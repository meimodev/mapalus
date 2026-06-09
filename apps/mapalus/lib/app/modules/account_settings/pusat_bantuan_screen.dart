import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Pusat bantuan. Maps to `screens-pesanan-profil.jsx` ScrHelp.
/// UI-only with static categories + FAQ.
class PusatBantuanScreen extends StatelessWidget {
  const PusatBantuanScreen({super.key});

  static const _categories = <(IconData, String)>[
    (Icons.restaurant_rounded, 'Makanan & Belanja'),
    (Icons.local_laundry_service_rounded, 'Laundry'),
    (Icons.directions_car_rounded, 'Antar Kota'),
    (Icons.account_balance_wallet_rounded, 'Pembayaran'),
    (Icons.person_rounded, 'Akun'),
    (Icons.confirmation_number_rounded, 'Voucher'),
  ];

  static const _faqs = <String>[
    'Cara membatalkan pesanan?',
    'Refund tidak masuk, bagaimana?',
    'Voucher tidak bisa dipakai',
    'Driver tidak datang',
    'Cara ubah alamat saat sedang pesan',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Pusat bantuan'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          const MSearch(placeholder: 'Cari topik bantuan'),
          SizedBox(height: 20.h),
          Text(
            'KATEGORI',
            style: BaseTypography.overline.copyWith(
              color: BaseColor.inkLo,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 10.h),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8.h,
            crossAxisSpacing: 8.w,
            childAspectRatio: 3.2,
            children: [
              for (final c in _categories)
                MCard(
                  onTap: () {},
                  padding: EdgeInsets.all(12.w),
                  radius: 12.r,
                  child: Row(
                    children: [
                      Container(
                        width: 32.w,
                        height: 32.w,
                        decoration: BoxDecoration(
                          color: BaseColor.brandSoft,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        alignment: Alignment.center,
                        child: Icon(c.$1, size: 16.sp, color: BaseColor.brand),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          c.$2,
                          style: BaseTypography.caption.copyWith(
                            color: BaseColor.inkHi,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: 20.h),
          Text(
            'PERTANYAAN POPULER',
            style: BaseTypography.overline.copyWith(
              color: BaseColor.inkLo,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 10.h),
          Container(
            decoration: BoxDecoration(
              color: BaseColor.surface,
              border: Border.all(color: BaseColor.border),
              borderRadius: BorderRadius.circular(20.r),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _faqs.length; i++) ...[
                  if (i != 0) const Divider(height: 1, color: BaseColor.border),
                  InkWell(
                    onTap: () {},
                    child: Padding(
                      padding: EdgeInsets.all(14.w),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _faqs[i],
                              style: BaseTypography.body.copyWith(
                                color: BaseColor.inkHi,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18.sp,
                            color: BaseColor.inkLo,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 20.h),
          MButton(
            full: true,
            size: MButtonSize.lg,
            variant: MButtonVariant.secondary,
            label: 'Chat dengan tim Mapalus',
            leading: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
