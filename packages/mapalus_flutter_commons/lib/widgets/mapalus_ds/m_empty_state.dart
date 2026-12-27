import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';
import 'm_button.dart';

/// Mapalus DS — Empty / blank-slate state.
class MEmptyState extends StatelessWidget {
  const MEmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: context.colors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon ?? Icons.inbox_outlined,
              size: 28.sp,
              color: context.colors.inkLo,
            ),
          ),
          SizedBox(height: 16.h),
          Text(title, textAlign: TextAlign.center, style: context.text.h3),
          if (subtitle != null) ...[
            SizedBox(height: 6.h),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: context.text.body.copyWith(color: context.colors.inkLo),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 20.h),
            MButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: MButtonVariant.secondary,
            ),
          ],
        ],
      ),
    );
  }
}
