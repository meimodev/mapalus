import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerPartnerInfoCard extends StatelessWidget {
  const ShimmerPartnerInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: BaseColor.surface,
      highlightColor: BaseColor.border,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
          vertical: BaseSize.h12,
        ),
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        child: Row(
          children: [
            Container(
              width: BaseSize.w48,
              height: BaseSize.w48,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              ),
            ),
            Gap.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: BaseSize.w80 + BaseSize.w24,
                    height: BaseSize.h12,
                    decoration: BoxDecoration(
                      color: BaseColor.border,
                      borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                    ),
                  ),
                  Gap.h8,
                  Container(
                    width: double.infinity,
                    height: BaseSize.h8,
                    decoration: BoxDecoration(
                      color: BaseColor.border,
                      borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                    ),
                  ),
                ],
              ),
            ),
            Gap.w12,
            Container(
              width: BaseSize.w20,
              height: BaseSize.w20,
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
