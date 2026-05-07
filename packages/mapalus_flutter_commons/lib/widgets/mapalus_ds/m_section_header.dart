import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Uppercase muted section label (e.g. "Pesan lagi").
class MSectionHeader extends StatelessWidget {
  const MSectionHeader({
    super.key,
    required this.label,
    this.action,
    this.padding,
  });

  final String label;
  final Widget? action;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 8.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: BaseTypography.overline.copyWith(
                color: BaseColor.inkLo,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
