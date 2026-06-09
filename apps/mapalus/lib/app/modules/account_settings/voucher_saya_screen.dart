import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Voucher saya. Maps to `screens-pesanan-profil.jsx` ScrVouchers.
/// UI-only: Aktif / Terpakai / Kedaluwarsa tabs over static sample data.
class VoucherSayaScreen extends StatefulWidget {
  const VoucherSayaScreen({super.key});

  @override
  State<VoucherSayaScreen> createState() => _VoucherSayaScreenState();
}

class _VoucherSayaScreenState extends State<VoucherSayaScreen> {
  int _tab = 0;
  static const _tabs = ['Aktif', 'Terpakai', 'Kedaluwarsa'];

  static const _active = <_Voucher>[
    _Voucher(
      code: 'TINU30',
      title: 'Diskon 30% Tinutuan',
      sub: 'Berlaku di Warung Tinutuan Megamas',
      exp: 'Berakhir 12 Mei',
    ),
    _Voucher(
      code: 'GROSIR50',
      title: 'Belanja hemat 50%',
      sub: 'Min. transaksi Rp 100.000',
      exp: 'Berakhir 30 Mei',
    ),
    _Voucher(
      code: 'LAUNDRY10K',
      title: 'Laundry potongan Rp 10.000',
      sub: 'Layanan apa saja',
      exp: 'Berakhir 9 Mei',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final vouchers = _tab == 0 ? _active : const <_Voucher>[];

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Voucher saya'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          // ── Segmented tabs ─────────────────────────────────────
          Row(
            children: [
              for (var i = 0; i < _tabs.length; i++) ...[
                if (i != 0) SizedBox(width: 8.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = i),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      decoration: BoxDecoration(
                        color: _tab == i
                            ? BaseColor.surface
                            : BaseColor.transparent,
                        border: Border.all(
                          color: _tab == i
                              ? BaseColor.border
                              : BaseColor.transparent,
                        ),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _tabs[i],
                        style: BaseTypography.caption.copyWith(
                          color: _tab == i ? BaseColor.inkHi : BaseColor.inkLo,
                          fontWeight: _tab == i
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
          SizedBox(height: 14.h),

          // ── Tukar kode row ─────────────────────────────────────
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: BaseColor.surface,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: BaseColor.borderStrong,
                  style: BorderStyle.solid,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 16.sp,
                    color: BaseColor.brand,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      'Punya kode voucher?',
                      style: BaseTypography.bodyStrong.copyWith(
                        color: BaseColor.inkHi,
                      ),
                    ),
                  ),
                  Text(
                    'Tukar',
                    style: BaseTypography.caption.copyWith(
                      color: BaseColor.brand,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 14.h),

          if (vouchers.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 40.h),
              child: MEmptyState(
                icon: Icons.confirmation_number_outlined,
                title: _tab == 1
                    ? 'Belum ada voucher terpakai'
                    : 'Tidak ada voucher kedaluwarsa',
                subtitle: 'Voucher akan muncul di sini.',
              ),
            )
          else
            for (final v in vouchers) ...[
              _VoucherCard(voucher: v),
              SizedBox(height: 10.h),
            ],
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({required this.voucher});

  final _Voucher voucher;

  @override
  Widget build(BuildContext context) {
    return MCard(
      child: Row(
        children: [
          Container(
            width: 56.w,
            height: 56.w,
            decoration: BoxDecoration(
              color: BaseColor.brand,
              borderRadius: BorderRadius.circular(14.r),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.confirmation_number_rounded,
              size: 26.sp,
              color: BaseColor.onBrand,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher.title,
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.inkHi,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  voucher.sub,
                  style: BaseTypography.caption.copyWith(color: BaseColor.ink),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: BaseColor.brandSoft,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      child: Text(
                        voucher.code,
                        style: BaseTypography.mono.copyWith(
                          color: BaseColor.brand,
                          letterSpacing: 0.6,
                          fontSize: 11.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      voucher.exp,
                      style: BaseTypography.caption.copyWith(
                        color: BaseColor.inkLo,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Voucher {
  const _Voucher({
    required this.code,
    required this.title,
    required this.sub,
    required this.exp,
  });

  final String code;
  final String title;
  final String sub;
  final String exp;
}
