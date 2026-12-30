import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

enum MToastTone { neutral, success, warning, danger, info }

/// Mapalus DS — Inline toast / alert banner.
class MToast extends StatelessWidget {
  const MToast({
    super.key,
    required this.message,
    this.title,
    this.tone = MToastTone.neutral,
    this.icon,
    this.onClose,
  });

  final String message;
  final String? title;
  final MToastTone tone;
  final IconData? icon;
  final VoidCallback? onClose;

  ({Color fg, Color bg}) _palette(BuildContext context) {
    switch (tone) {
      case MToastTone.success:
        return (fg: context.colors.success, bg: context.colors.successSoft);
      case MToastTone.warning:
        return (fg: context.colors.warning, bg: context.colors.warningSoft);
      case MToastTone.danger:
        return (fg: context.colors.danger, bg: context.colors.dangerSoft);
      case MToastTone.info:
        return (fg: context.colors.info, bg: context.colors.infoSoft);
      case MToastTone.neutral:
        return (fg: context.colors.ink, bg: context.colors.surfaceAlt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _palette(context);
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 8.w, 12.h),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? Icons.info_outline_rounded, size: 18.sp, color: p.fg),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: context.text.bodyStrong.copyWith(color: p.fg),
                  ),
                if (title != null) SizedBox(height: 2.h),
                Text(
                  message,
                  style: context.text.body.copyWith(color: context.colors.ink),
                ),
              ],
            ),
          ),
          if (onClose != null)
            IconButton(
              tooltip: 'Tutup',
              icon: Icon(Icons.close_rounded, size: 16.sp),
              color: context.colors.inkLo,
              onPressed: onClose,
            ),
        ],
      ),
    );
  }
}
