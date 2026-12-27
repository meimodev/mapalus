import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Generic card shell.
///
/// Surface bg + 1px border + 16-radius. All Mapalus cards (merchant /
/// product / order / address / payment row etc.) build on this.
class MCard extends StatelessWidget {
  const MCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.background,
    this.borderColor,
    this.radius,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? background;
  final Color? borderColor;
  final double? radius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? 16.r;
    final body = Container(
      padding: padding ?? EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: background ?? context.colors.surface,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: borderColor ?? context.colors.border),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: context.colors.shadow,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: child,
    );

    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r),
        child: body,
      ),
    );
  }
}
