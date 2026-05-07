import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';
import 'm_card.dart';

/// Mapalus DS — Large service tile used on the home screen.
///
/// Layout per screens-consumer.jsx ScrHome: icon tile + title + subtitle +
/// chevron arrow.
class MServiceCard extends StatelessWidget {
  const MServiceCard({
    super.key,
    required this.icon,
    required this.label,
    required this.subtitle,
    this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return MCard(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 18.h),
      child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: BaseColor.brandSoft,
              borderRadius: BorderRadius.circular(14.r),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor ?? BaseColor.brand, size: 24.sp),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: BaseTypography.bodyLg.copyWith(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    height: 20 / 16,
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  subtitle,
                  style: BaseTypography.caption.copyWith(
                    color: BaseColor.inkLo,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_rounded,
            color: BaseColor.inkLo,
            size: 16.sp,
          ),
        ],
      ),
    );
  }
}
