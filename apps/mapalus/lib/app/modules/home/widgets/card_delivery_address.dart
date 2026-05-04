import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Delivery address card — updated for new design system
class CardDeliveryAddress extends StatelessWidget {
  const CardDeliveryAddress({
    super.key,
    required this.address,
    required this.onPressed,
  });

  final String address;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      borderRadius: BorderRadius.circular(BaseSize.radiusMd),
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: BaseSize.w12,
            vertical: BaseSize.h12,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: BaseColor.border),
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.map_outlined,
                color: BaseColor.accent,
              ),
              Gap.w12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      "Alamat Pengantaran",
                      style: BaseTypography.bodyMedium,
                    ),
                    Text(
                      address,
                      overflow: TextOverflow.ellipsis,
                      style: BaseTypography.small,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
