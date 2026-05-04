import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class CardPartnerStatusWidget extends StatelessWidget {
  const CardPartnerStatusWidget({
    super.key,
    required this.title,
    required this.value,
    this.color,
    this.onPressed,
  });

  final String title;
  final String value;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColor.surface,
      clipBehavior: Clip.hardEdge,
      borderOnForeground: false,
      shape: ContinuousRectangleBorder(
        side: BorderSide(color: color ?? BaseColor.border, width: 3),
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
      ),
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BaseSize.w12,
            vertical: BaseSize.h12,
          ),
          child: Column(
            children: [
              Text(title, style: BaseTypography.small.toMuted),
              Gap.h4,
              Text(
                value,
                style: BaseTypography.heading.bold.copyWith(
                  color: color ?? BaseColor.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
