import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Profil — Alamat tersimpan. Maps to `screens-pesanan-profil.jsx`
/// ScrSavedAddresses. UI-only with static sample data.
class AlamatTersimpanScreen extends StatelessWidget {
  const AlamatTersimpanScreen({super.key});

  static const _addresses = <_Address>[
    _Address(
      tag: 'Rumah',
      icon: Icons.home_rounded,
      address: 'Jl. Piere Tendean, Megamas Blok B-12',
      detail: 'Manado, Sulut · default',
      primary: true,
    ),
    _Address(
      tag: 'Kantor',
      icon: Icons.business_center_rounded,
      address: 'Mantos 3 Lt. 4, Boulevard',
      detail: 'Manado, Sulut',
    ),
    _Address(
      tag: 'Rumah ortu',
      icon: Icons.location_on_rounded,
      address: 'Jl. Sam Ratulangi 88, Tomohon',
      detail: 'Tomohon, Sulut',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: const MAppBar(title: 'Alamat tersimpan'),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 100.h),
        itemCount: _addresses.length,
        separatorBuilder: (_, _) => SizedBox(height: 10.h),
        itemBuilder: (_, i) {
          final a = _addresses[i];
          return MCard(
            borderColor: a.primary ? BaseColor.brand : BaseColor.border,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: BaseColor.brandSoft,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  alignment: Alignment.center,
                  child: Icon(a.icon, size: 16.sp, color: BaseColor.brand),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            a.tag,
                            style: BaseTypography.bodyStrong.copyWith(
                              color: BaseColor.inkHi,
                            ),
                          ),
                          if (a.primary) ...[
                            SizedBox(width: 6.w),
                            const MBadge(
                              label: 'Utama',
                              tone: MBadgeTone.brand,
                              dense: true,
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        a.address,
                        style: BaseTypography.caption.copyWith(
                          color: BaseColor.ink,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        a.detail,
                        style: BaseTypography.caption.copyWith(
                          color: BaseColor.inkLo,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.more_horiz_rounded,
                  size: 18.sp,
                  color: BaseColor.inkLo,
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: MButton(
            full: true,
            size: MButtonSize.lg,
            label: 'Tambah alamat baru',
            leading: const Icon(Icons.add_rounded),
            onPressed: () {},
          ),
        ),
      ),
    );
  }
}

class _Address {
  const _Address({
    required this.tag,
    required this.icon,
    required this.address,
    required this.detail,
    this.primary = false,
  });

  final String tag;
  final IconData icon;
  final String address;
  final String detail;
  final bool primary;
}
