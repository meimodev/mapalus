import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

class MTimelineStep {
  const MTimelineStep({
    required this.title,
    this.subtitle,
    this.timestamp,
    this.icon,
  });
  final String title;
  final String? subtitle;
  final String? timestamp;
  final IconData? icon;
}

/// Mapalus DS — Vertical status timeline (order tracking).
class MStatusTimeline extends StatelessWidget {
  const MStatusTimeline({
    super.key,
    required this.steps,
    required this.activeIndex,
  });

  final List<MTimelineStep> steps;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < steps.length; i++)
          _row(context, steps[i], i, i == steps.length - 1),
      ],
    );
  }

  Widget _row(BuildContext context, MTimelineStep step, int i, bool last) {
    final completed = i < activeIndex;
    final active = i == activeIndex;
    final color = completed || active
        ? context.colors.brand
        : context.colors.borderStrong;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28.w,
                height: 28.w,
                decoration: BoxDecoration(
                  color: completed || active
                      ? context.colors.brand
                      : context.colors.surfaceAlt,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Icon(
                  step.icon ??
                      (completed ? Icons.check_rounded : Icons.circle_outlined),
                  size: 14.sp,
                  color: completed || active
                      ? context.colors.onBrand
                      : context.colors.inkLo,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: completed
                        ? context.colors.brand
                        : context.colors.border,
                  ),
                ),
            ],
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18.h, top: 2.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: context.text.bodyStrong.copyWith(
                      color: completed || active
                          ? context.colors.inkHi
                          : context.colors.inkLo,
                    ),
                  ),
                  if (step.subtitle != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      step.subtitle!,
                      style: context.text.caption.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                  ],
                  if (step.timestamp != null) ...[
                    SizedBox(height: 4.h),
                    Text(step.timestamp!, style: context.text.caption),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
