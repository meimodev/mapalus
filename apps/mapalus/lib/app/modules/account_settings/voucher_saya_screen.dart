import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Voucher saya. Maps to `screens-pesanan-profil.jsx` ScrVouchers.
///
/// The Aktif tab watches the user-vouchers provider (empty in prod until
/// issuance ships → [MEmptyState]); Terpakai / Kedaluwarsa stay empty (R6).
class VoucherSayaScreen extends ConsumerStatefulWidget {
  const VoucherSayaScreen({super.key});

  @override
  ConsumerState<VoucherSayaScreen> createState() => _VoucherSayaScreenState();
}

class _VoucherSayaScreenState extends ConsumerState<VoucherSayaScreen> {
  int _tab = 0;
  static const _tabs = ['Aktif', 'Terpakai', 'Kedaluwarsa'];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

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

          _buildContent(user),
        ],
      ),
    );
  }

  Widget _buildContent(UserApp? user) {
    if (_tab != 0) {
      return Padding(
        padding: EdgeInsets.only(top: 40.h),
        child: MEmptyState(
          icon: Icons.confirmation_number_outlined,
          title: _tab == 1
              ? 'Belum ada voucher terpakai'
              : 'Tidak ada voucher kedaluwarsa',
          subtitle: 'Voucher akan muncul di sini.',
        ),
      );
    }

    if (user == null) {
      return Padding(
        padding: EdgeInsets.only(top: 40.h),
        child: const MEmptyState(
          icon: Icons.confirmation_number_outlined,
          title: 'Masuk untuk lihat voucher',
          subtitle: 'Voucher tersimpan butuh akun.',
        ),
      );
    }

    final vouchersAsync = ref.watch(userVouchersProvider(user.id));
    return vouchersAsync.when(
      loading: () => Padding(
        padding: EdgeInsets.only(top: 40.h),
        child: const Center(
          child: CircularProgressIndicator(color: BaseColor.brand),
        ),
      ),
      error: (e, _) => Padding(
        padding: EdgeInsets.only(top: 40.h),
        child: MEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Gagal memuat',
          subtitle: AppException.messageOf(e),
        ),
      ),
      data: (vouchers) {
        if (vouchers.isEmpty) {
          return Padding(
            padding: EdgeInsets.only(top: 40.h),
            child: const MEmptyState(
              icon: Icons.confirmation_number_outlined,
              title: 'Belum ada voucher aktif',
              subtitle: 'Voucher akan muncul di sini.',
            ),
          );
        }
        return Column(
          children: [
            for (final v in vouchers) ...[
              _VoucherCard(voucher: v),
              SizedBox(height: 10.h),
            ],
          ],
        );
      },
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({required this.voucher});

  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    final title = voucher.description.isNotEmpty
        ? voucher.description
        : 'Diskon ${(voucher.discount * 100).toStringAsFixed(0)}%';
    final exp = voucher.expiresAt == null
        ? 'Tanpa kedaluwarsa'
        : 'Berakhir ${voucher.expiresAt!.ddMmmm}';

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
                  title,
                  style: BaseTypography.bodyStrong.copyWith(
                    color: BaseColor.inkHi,
                  ),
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
                      exp,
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
