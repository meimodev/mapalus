import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Floating cart bar (sticky bottom).
class MFloatingCartBar extends StatelessWidget {
  const MFloatingCartBar({
    super.key,
    required this.itemCount,
    required this.totalLabel,
    required this.onTap,
    this.actionLabel = 'Lihat keranjang',
  });

  final int itemCount;
  final String totalLabel;
  final VoidCallback onTap;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 60.h,
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            decoration: BoxDecoration(
              color: BaseColor.brand,
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33F59500),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: BaseColor.onBrand,
                    borderRadius: BorderRadius.circular(999.r),
                  ),
                  child: Text(
                    '$itemCount',
                    style: BaseTypography.bodyStrong.copyWith(
                      color: BaseColor.brand,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Text(
                  actionLabel,
                  style: BaseTypography.button.copyWith(
                    color: BaseColor.onBrand,
                  ),
                ),
                const Spacer(),
                Text(
                  totalLabel,
                  style: BaseTypography.button.copyWith(
                    color: BaseColor.onBrand,
                  ),
                ),
                SizedBox(width: 6.w),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 18.sp,
                  color: BaseColor.onBrand,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
