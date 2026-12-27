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
      color: context.colors.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60.h,
            child: Row(
              children: List.generate(items.length, (i) {
                final item = items[i];
                final active = i == currentIndex;
                return Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    splashColor: context.colors.brandSoft,
                    highlightColor: context.colors.brandSoft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          active ? (item.activeIcon ?? item.icon) : item.icon,
                          size: 22.sp,
                          color: active
                              ? context.colors.brand
                              : context.colors.inkLo,
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          item.label,
                          style: context.text.tab.copyWith(
                            color: active
                                ? context.colors.brandInk
                                : context.colors.inkLo,
                          ),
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
