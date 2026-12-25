import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Pill-shaped search row.
class MSearch extends StatelessWidget {
  const MSearch({
    super.key,
    this.placeholder = 'Cari di Mapalus',
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onFilterTap,
    this.autofocus = false,
  });

  final String placeholder;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onFilterTap;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: BaseColor.surfaceAlt,
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(color: BaseColor.border),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18.sp, color: BaseColor.inkLo),
          SizedBox(width: 10.w),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              cursorColor: BaseColor.brand,
              style: BaseTypography.body.copyWith(color: BaseColor.inkHi),
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: placeholder,
                hintStyle: BaseTypography.body.copyWith(color: BaseColor.inkLo),
                filled: false,
              ),
            ),
          ),
          if (onFilterTap != null)
            GestureDetector(
              onTap: onFilterTap,
              behavior: HitTestBehavior.opaque,
              child: Icon(
                Icons.tune_rounded,
                size: 18.sp,
                color: BaseColor.inkLo,
              ),
            ),
        ],
      ),
    );
  }
}
