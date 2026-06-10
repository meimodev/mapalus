import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Navigation args for [OrderHelpScreen]. App-only concern (not commons): an
/// optional [topic] pre-selects a help topic — e.g. "Batalkan pesanan" routes
/// here so cancel intent isn't discarded (CONTEXT: Batalkan = request via
/// Bantuan).
class OrderHelpArgs {
  const OrderHelpArgs({this.orderId, this.topic});

  final String? orderId;
  final String? topic;
}

/// Pesanan — Bantuan. Maps to `screens-pesanan-profil.jsx` ScrOrderHelp.
/// UI-only: tapping an issue shows a confirmation snackbar.
class OrderHelpScreen extends StatelessWidget {
  const OrderHelpScreen({super.key, this.orderId, this.topic});

  final String? orderId;

  /// Topic key to pre-select/highlight (see [_issues] 4th field).
  final String? topic;

  static const _issues = <(IconData, String, String, String)>[
    (
      Icons.restaurant_rounded,
      'Pesanan tidak sesuai',
      'Item kurang, salah, atau rusak',
      'tidak-sesuai',
    ),
    (
      Icons.schedule_rounded,
      'Pesanan terlambat',
      'Lebih lama dari estimasi',
      'terlambat',
    ),
    (
      Icons.location_on_rounded,
      'Salah alamat / lokasi',
      'Driver kesulitan menemukan kamu',
      'alamat',
    ),
    (
      Icons.phone_rounded,
      'Tidak bisa hubungi driver',
      'Telepon / chat tidak terjawab',
      'driver',
    ),
    (
      Icons.account_balance_wallet_rounded,
      'Masalah pembayaran',
      'Refund atau saldo tidak masuk',
      'pembayaran',
    ),
    (
      Icons.cancel_outlined,
      'Batalkan pesanan',
      'Ajukan pembatalan pesanan ini',
      'batalkan',
    ),
    (Icons.info_rounded, 'Lainnya', 'Saya akan jelaskan masalahnya', 'lainnya'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Bantuan pesanan'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 32.h),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan ${orderId ?? '#MPL-29481'}',
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Apa yang bisa kami bantu?',
                  style: BaseTypography.displayMd,
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          for (final issue in _issues) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.r),
                border: topic == issue.$4
                    ? Border.all(color: BaseColor.brand, width: 1.5)
                    : null,
              ),
              child: MCard(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Tim kami akan menindaklanjuti: ${issue.$2}',
                      ),
                    ),
                  );
                },
                child: Row(
                  children: [
                    Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: BoxDecoration(
                        color: BaseColor.brandSoft,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        issue.$1,
                        size: 16.sp,
                        color: BaseColor.brand,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            issue.$2,
                            style: BaseTypography.bodyStrong.copyWith(
                              color: BaseColor.inkHi,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            issue.$3,
                            style: BaseTypography.caption.copyWith(
                              color: BaseColor.inkLo,
                            ),
                          ),
                        ],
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
            SizedBox(height: 8.h),
          ],
        ],
      ),
    );
  }
}
