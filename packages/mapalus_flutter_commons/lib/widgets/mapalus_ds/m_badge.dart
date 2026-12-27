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

  ({Color fg, Color bg}) _palette(BuildContext context) {
    switch (tone) {
      case MBadgeTone.brand:
        return (fg: context.colors.brandInk, bg: context.colors.brandSoft);
      case MBadgeTone.success:
        return (fg: context.colors.success, bg: context.colors.successSoft);
      case MBadgeTone.warning:
        return (fg: context.colors.warning, bg: context.colors.warningSoft);
      case MBadgeTone.danger:
        return (fg: context.colors.danger, bg: context.colors.dangerSoft);
      case MBadgeTone.info:
        return (fg: context.colors.info, bg: context.colors.infoSoft);
      case MBadgeTone.neutral:
        return (fg: context.colors.ink, bg: context.colors.surfaceAlt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _palette(context);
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
            style: context.text.caption.w600.copyWith(
              color: p.fg,
              fontSize: dense ? 10.sp : 11.sp,
            ),
          ),
        ],
      ),
    );
  }
}
