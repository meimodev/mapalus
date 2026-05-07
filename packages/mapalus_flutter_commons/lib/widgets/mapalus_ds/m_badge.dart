import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

enum MBadgeTone { neutral, brand, success, warning, danger, info }

/// Mapalus DS — Status pill / badge.
class MBadge extends StatelessWidget {
  const MBadge({
    super.key,
    required this.label,
    this.tone = MBadgeTone.neutral,
    this.leading,
    this.dense = false,
  });

  final String label;
  final MBadgeTone tone;
  final Widget? leading;
  final bool dense;

  ({Color fg, Color bg}) _palette() {
    switch (tone) {
      case MBadgeTone.brand:
        return (fg: BaseColor.brand, bg: BaseColor.brandSoft);
      case MBadgeTone.success:
        return (fg: BaseColor.success, bg: BaseColor.successSoft);
      case MBadgeTone.warning:
        return (fg: BaseColor.warning, bg: BaseColor.warningSoft);
      case MBadgeTone.danger:
        return (fg: BaseColor.danger, bg: BaseColor.dangerSoft);
      case MBadgeTone.info:
        return (fg: BaseColor.info, bg: BaseColor.infoSoft);
      case MBadgeTone.neutral:
        return (fg: BaseColor.ink, bg: BaseColor.surfaceAlt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _palette();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8.w : 10.w,
        vertical: dense ? 4.h : 6.h,
      ),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            IconTheme(
              data: IconThemeData(color: p.fg, size: 12.sp),
              child: leading!,
            ),
            SizedBox(width: 4.w),
          ],
          Text(
            label,
            style: BaseTypography.caption.copyWith(
              color: p.fg,
              fontWeight: FontWeight.w600,
              fontSize: dense ? 10.sp : 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}
