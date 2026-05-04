import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

class CardPartnerInfoWidget extends StatelessWidget {
  const CardPartnerInfoWidget({
    super.key,
    required this.name,
    required this.location,
    this.imageUrl = '',
    this.onPressed,
  });

  final String name;
  final String location;
  final String imageUrl;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      clipBehavior: Clip.hardEdge,
      borderRadius: BorderRadius.circular(BaseSize.radiusMd),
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
              Container(
                width: BaseSize.w48,
                height: BaseSize.w48,
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  color: BaseColor.background,
                  borderRadius: BorderRadius.circular(BaseSize.radiusMd),
                ),
                child: imageUrl.isNotEmpty
                    ? CustomImage(imageUrl: imageUrl)
                    : const Icon(Icons.store_rounded, color: BaseColor.muted),
              ),
              Gap.w12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: BaseTypography.bodyMedium.bold),
                    Text(location, style: BaseTypography.small.toMuted),
                  ],
                ),
              ),
              if (onPressed != null) ...[
                Gap.w12,
                const Icon(Icons.edit_rounded, color: BaseColor.accent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
