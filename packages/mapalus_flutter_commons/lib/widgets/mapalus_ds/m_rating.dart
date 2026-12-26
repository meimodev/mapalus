import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — A star with the average rating, or "Baru" before the first one.
class MRating extends StatelessWidget {
  const MRating(this.rating, {super.key});

  final double rating;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.star_rounded, size: 14.sp, color: BaseColor.brand),
      SizedBox(width: 4.w),
      Text(
        rating > 0 ? rating.toStringAsFixed(1) : 'Baru',
        style: BaseTypography.small.copyWith(
          color: BaseColor.inkHi,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
