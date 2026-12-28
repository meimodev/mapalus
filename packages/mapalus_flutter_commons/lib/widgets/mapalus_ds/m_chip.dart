import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Filter / segment chip.
class MChip extends StatelessWidget {
  const MChip({
    super.key,
    required this.label,
    this.active = false,
    this.onTap,
    this.leading,
  });

  final String label;
  final bool active;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final fg = active ? context.colors.onBrand : context.colors.ink;
    final bg = active ? context.colors.brand : context.colors.surfaceAlt;
    final border = active ? context.colors.brand : context.colors.border;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 32.h,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999.r),
          border: Border.all(color: border),
        ),
        // As wide as its label, also in a Wrap.
        child: Center(
          widthFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                IconTheme(
                  data: IconThemeData(color: fg, size: 14.sp),
                  child: leading!,
                ),
                SizedBox(width: 6.w),
              ],
              Text(label, style: context.text.caption.w600.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
