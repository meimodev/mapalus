import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Floating cart bar (sticky bottom).
class MFloatingCartBar extends StatelessWidget {
  const MFloatingCartBar({
    super.key,
    required this.itemCount,
    required this.title,
    this.subtitle,
    required this.totalLabel,
    required this.onTap,
  });

  final int itemCount;

  /// What is in the basket.
  final String title;

  /// Which shop it is from.
  final String? subtitle;
  final String totalLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
        child: Semantics(
          button: true,
          hint: 'Lihat keranjang',
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              constraints: BoxConstraints(minHeight: 60.h),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: context.colors.brand,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: context.colors.glow,
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.onBrand,
                      borderRadius: BorderRadius.circular(999.r),
                    ),
                    child: Text(
                      '$itemCount',
                      style: context.text.bodyStrong.copyWith(
                        color: context.colors.brand,
                        fontSize: 12.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: context.text.button.copyWith(
                            color: context.colors.onBrand,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: context.text.small.copyWith(
                              color: context.colors.onBrand,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12.w),
                  // A long total shrinks: cutting it off would hide the price.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 120.w),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        totalLabel,
                        style: context.text.button.tabular.copyWith(
                          color: context.colors.onBrand,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18.sp,
                    color: context.colors.onBrand,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
