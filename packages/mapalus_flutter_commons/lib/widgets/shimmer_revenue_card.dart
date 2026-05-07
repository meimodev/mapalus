import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerRevenueCard extends StatelessWidget {
  const ShimmerRevenueCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: BaseColor.surface,
      highlightColor: BaseColor.border,
      child: Container(
        padding: EdgeInsets.all(BaseSize.w16),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: BaseSize.w80,
              height: BaseSize.h8,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
            ),
            Gap.h4,
            Container(
              width: BaseSize.w80 + BaseSize.w40,
              height: BaseSize.h20,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
            ),
            Gap.h8,
            Container(
              width: BaseSize.w80 + BaseSize.w24,
              height: BaseSize.h12,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
