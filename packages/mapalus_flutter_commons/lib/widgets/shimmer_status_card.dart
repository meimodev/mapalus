import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerStatusCard extends StatelessWidget {
  const ShimmerStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: BaseColor.surface,
      highlightColor: BaseColor.border,
      child: Container(
        decoration: BoxDecoration(
          color: BaseColor.surface,
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: BaseColor.border),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: BaseSize.w12,
          vertical: BaseSize.h12,
        ),
        child: Column(
          children: [
            Container(
              width: BaseSize.w40,
              height: BaseSize.h8,
              decoration: BoxDecoration(
                color: BaseColor.border,
                borderRadius: BorderRadius.circular(BaseSize.radiusSm),
              ),
            ),
            Gap.h4,
            Container(
              width: BaseSize.w20,
              height: BaseSize.h16,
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
