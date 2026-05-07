import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Bottom tab bar.
///
/// 5 fixed slots per design: Beranda, Cari, Pesanan, Pesan, Profil.
/// Brand color for active, muted ink for inactive.
class MTabItem {
  const MTabItem({required this.label, required this.icon, this.activeIcon});
  final String label;
  final IconData icon;
  final IconData? activeIcon;
}

class MTabBar extends StatelessWidget {
  const MTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<MTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: BaseColor.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60.h,
            child: Row(
              children: List.generate(items.length, (i) {
                final item = items[i];
                final active = i == currentIndex;
                final color = active ? BaseColor.brand : BaseColor.inkLo;
                return Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    splashColor: BaseColor.brandSoft,
                    highlightColor: BaseColor.brandSoft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          active ? (item.activeIcon ?? item.icon) : item.icon,
                          size: 22.sp,
                          color: color,
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          item.label,
                          style: BaseTypography.tab.copyWith(color: color),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
